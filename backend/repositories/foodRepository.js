const crypto = require('crypto');
const db = require('../config/db');

let cachedDonationTable = null;
let cachedUserNameColumn = null;
let cachedHasTasksTable = null;
let cachedSupportTablesEnsured = false;
let cachedDonationColumns = null;

async function resolveDonationTable() {
    if (cachedDonationTable) return cachedDonationTable;

    const [ma] = await db.query("SHOW TABLES LIKE 'food_donations'");
    if (ma.length > 0) {
        cachedDonationTable = { name: 'food_donations', kind: 'ma' };
        return cachedDonationTable;
    }

    const [legacy] = await db.query("SHOW TABLES LIKE 'donations'");
    if (legacy.length > 0) {
        cachedDonationTable = { name: 'donations', kind: 'legacy' };
        return cachedDonationTable;
    }

    throw new Error("No donations table found (expected 'food_donations' or 'donations').");
}

async function resolveUserNameColumn() {
    if (cachedUserNameColumn) return cachedUserNameColumn;

    const [columns] = await db.query('SHOW COLUMNS FROM users');
    const names = columns.map((c) => c.Field);
    if (names.includes('name')) return (cachedUserNameColumn = 'name');
    if (names.includes('organization_name')) return (cachedUserNameColumn = 'organization_name');
    if (names.includes('full_name')) return (cachedUserNameColumn = 'full_name');
    return (cachedUserNameColumn = 'id');
}

async function resolveHasTasksTable() {
    if (cachedHasTasksTable !== null) return cachedHasTasksTable;
    const [rows] = await db.query("SHOW TABLES LIKE 'tasks'");
    cachedHasTasksTable = rows.length > 0;
    return cachedHasTasksTable;
}

function normalizeLegacyFoodCategory(value) {
    const v = (value ?? '').toString().toLowerCase();
    if (v.includes('non')) return 'Non-Vegetarian';
    if (v.includes('veg')) return 'Vegetarian';
    if (['chicken', 'mutton', 'beef', 'pork', 'fish', 'egg', 'meat'].some((w) => v.includes(w))) {
        return 'Non-Vegetarian';
    }
    return 'Vegetarian';
}

function mapLegacyDonationToMa(row) {
    return {
        id: row.id,
        donor_id: row.donor_id,
        item_name: row.food_items,
        category: row.food_category,
        quantity: String(row.quantity ?? ''),
        cooked_time: row.preparation_time,
        expiry_time: row.expiry_time,
        storage_type: 'Room Temp',
        pickup_location: row.pickup_address,
        latitude: row.latitude,
        longitude: row.longitude,
        image_url: null,
        status: row.status,
        donor_name: row.donor_name,
        created_at: row.created_at,
        remaining_quantity: row.quantity ?? null,
    };
}

async function ensureSupportTables() {
    if (cachedSupportTablesEnsured) return;

    await db.query(`
        CREATE TABLE IF NOT EXISTS food_safety_checks (
            id INT AUTO_INCREMENT PRIMARY KEY,
            donation_id INT NOT NULL,
            food_type VARCHAR(50),
            packaging_type VARCHAR(50),
            reheated TINYINT(1) DEFAULT 0,
            reheated_count INT DEFAULT 0,
            smell_condition VARCHAR(50),
            quality_score INT DEFAULT 100,
            safety_status VARCHAR(20),
            reasons TEXT,
            ai_flags TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            UNIQUE KEY unique_donation_safety (donation_id)
        )
    `);

    await db.query(`
        CREATE TABLE IF NOT EXISTS food_events (
            id INT AUTO_INCREMENT PRIMARY KEY,
            donor_id INT NOT NULL,
            event_name VARCHAR(255) NOT NULL,
            event_date DATE,
            event_time TIME,
            event_location VARCHAR(255),
            expected_attendees INT DEFAULT 0,
            prepared_servings INT DEFAULT 0,
            actual_consumption INT DEFAULT 0,
            predicted_surplus INT DEFAULT 0,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    `);

    await db.query(`
        CREATE TABLE IF NOT EXISTS donation_details (
            id INT AUTO_INCREMENT PRIMARY KEY,
            donation_id INT NOT NULL UNIQUE,
            event_id INT NULL,
            remaining_quantity VARCHAR(100),
            prepared_servings INT DEFAULT 0,
            expected_attendees INT DEFAULT 0,
            actual_consumption INT DEFAULT 0,
            predicted_surplus INT DEFAULT 0,
            manual_surplus_marked TINYINT(1) DEFAULT 0,
            threshold_triggered TINYINT(1) DEFAULT 0,
            storage_condition VARCHAR(50),
            status_color VARCHAR(20) DEFAULT 'green',
            last_inventory_update TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    `);

    await db.query(`
        CREATE TABLE IF NOT EXISTS donation_verification (
            id INT AUTO_INCREMENT PRIMARY KEY,
            donation_id INT NOT NULL UNIQUE,
            qr_token VARCHAR(120) NOT NULL,
            delivery_otp VARCHAR(10) NOT NULL,
            otp_verified TINYINT(1) DEFAULT 0,
            verified_at DATETIME NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    `);

    await db.query(`
        CREATE TABLE IF NOT EXISTS donation_receipts (
            id INT AUTO_INCREMENT PRIMARY KEY,
            donation_id INT NOT NULL UNIQUE,
            receipt_code VARCHAR(64) NOT NULL,
            recipient_name VARCHAR(255) DEFAULT '',
            delivery_confirmed_by VARCHAR(255) DEFAULT '',
            notes TEXT,
            generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    `);

    const [columns] = await db.query("SHOW COLUMNS FROM food_donations");
    cachedDonationColumns = columns.map((c) => c.Field);
    if (!cachedDonationColumns.includes('client_request_id')) {
        await db.query('ALTER TABLE food_donations ADD COLUMN client_request_id VARCHAR(64) UNIQUE');
        cachedDonationColumns.push('client_request_id');
    }

    cachedSupportTablesEnsured = true;
}

function createToken(prefix) {
    return `${prefix}_${crypto.randomBytes(6).toString('hex')}`;
}

class FoodRepository {
    async create(foodData) {
        await ensureSupportTables();
        const { name: tableName, kind } = await resolveDonationTable();

        if (kind === 'ma') {
            const {
                donor_id,
                item_name,
                category,
                quantity,
                cooked_time,
                expiry_time,
                storage_type,
                pickup_location,
                latitude,
                longitude,
                image_url,
                client_request_id,
            } = foodData;

            let result;
            try {
                [result] = await db.query(
                    `INSERT INTO ${tableName} (donor_id, item_name, category, quantity, cooked_time, expiry_time, storage_type, pickup_location, latitude, longitude, image_url, status, client_request_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
                    [donor_id, item_name, category, quantity, cooked_time, expiry_time, storage_type, pickup_location, latitude, longitude, image_url, 'Waiting for Pickup', client_request_id]
                );
            } catch (error) {
                if (error && String(error.code) === 'ER_DUP_ENTRY' && client_request_id) {
                    const [rows] = await db.query(
                        `SELECT id FROM ${tableName} WHERE client_request_id = ? LIMIT 1`,
                        [client_request_id]
                    );
                    if (rows[0]) {
                        return {
                            donationId: rows[0].id,
                            duplicate: true,
                        };
                    }
                }
                throw error;
            }

            let eventId = null;
            if (foodData.event_name) {
                const [eventResult] = await db.query(
                    `
                    INSERT INTO food_events
                        (donor_id, event_name, event_date, event_time, event_location, expected_attendees, prepared_servings, actual_consumption, predicted_surplus)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    `,
                    [
                        donor_id,
                        foodData.event_name,
                        foodData.event_date || null,
                        foodData.event_time || null,
                        foodData.event_location || pickup_location || '',
                        Number(foodData.expected_attendees || 0),
                        Number(foodData.prepared_servings || 0),
                        Number(foodData.actual_consumption || 0),
                        Number(foodData.predicted_surplus || 0),
                    ]
                );
                eventId = eventResult.insertId;
            }

            await db.query(
                `
                INSERT INTO donation_details
                    (donation_id, event_id, remaining_quantity, prepared_servings, expected_attendees, actual_consumption, predicted_surplus, manual_surplus_marked, threshold_triggered, storage_condition, status_color)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                `,
                [
                    result.insertId,
                    eventId,
                    foodData.remaining_quantity || quantity,
                    Number(foodData.prepared_servings || 0),
                    Number(foodData.expected_attendees || 0),
                    Number(foodData.actual_consumption || 0),
                    Number(foodData.predicted_surplus || 0),
                    foodData.manual_surplus_marked ? 1 : 0,
                    foodData.threshold_triggered ? 1 : 0,
                    foodData.storage_type || foodData.storage_condition || storage_type,
                    foodData.status_color || 'green',
                ]
            );

            await db.query(
                `
                INSERT INTO donation_verification (donation_id, qr_token, delivery_otp)
                VALUES (?, ?, ?)
                `,
                [
                    result.insertId,
                    createToken('QR'),
                    String(Math.floor(100000 + Math.random() * 900000)),
                ]
            );

            return {
                donationId: result.insertId,
                duplicate: false,
            };
        }

        const donor_id = foodData.donor_id;
        const food_category = normalizeLegacyFoodCategory(foodData.category);
        const quantity = Number.parseInt(String(foodData.quantity ?? '').replace(/[^\d]/g, ''), 10) || 1;
        const food_items = String(foodData.item_name ?? foodData.category ?? '').trim() || 'Food';
        const preparation_time = foodData.cooked_time;
        const expiry_time = foodData.expiry_time;
        const latitude = foodData.latitude ?? null;
        const longitude = foodData.longitude ?? null;
        const pickup_address = foodData.pickup_location ?? '';

        const [result] = await db.query(
            `INSERT INTO ${tableName} (donor_id, food_category, quantity, food_items, preparation_time, expiry_time, latitude, longitude, pickup_address) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [donor_id, food_category, quantity, food_items, preparation_time, expiry_time, latitude, longitude, pickup_address]
        );
        return result.insertId;
    }

    async getByDonorId(donor_id) {
        await ensureSupportTables();
        const { name: tableName, kind } = await resolveDonationTable();

        if (kind === 'ma') {
            const [rows] = await db.query(`
                SELECT f.*, d.remaining_quantity, d.predicted_surplus, d.status_color, e.event_name
                FROM ${tableName} f
                LEFT JOIN donation_details d ON f.id = d.donation_id
                LEFT JOIN food_events e ON d.event_id = e.id
                WHERE f.donor_id = ?
                ORDER BY f.created_at DESC
            `, [donor_id]);
            return rows;
        }

        const [rows] = await db.query(`SELECT * FROM ${tableName} WHERE donor_id = ?`, [donor_id]);
        return rows.map(mapLegacyDonationToMa);
    }

    async getStats(donor_id) {
        await ensureSupportTables();
        const { name: tableName, kind } = await resolveDonationTable();

        if (kind === 'ma') {
            const [totalSaved] = await db.query(
                `SELECT SUM(quantity + 0) as total FROM ${tableName} WHERE donor_id = ? AND status = ?`,
                [donor_id, 'Delivered']
            );
            const [activeDonations] = await db.query(`
                SELECT f.*, d.remaining_quantity, d.predicted_surplus, d.status_color, e.event_name
                FROM ${tableName} f
                LEFT JOIN donation_details d ON f.id = d.donation_id
                LEFT JOIN food_events e ON d.event_id = e.id
                WHERE f.donor_id = ? AND f.status NOT IN (?, ?)
                ORDER BY f.created_at DESC
            `, [donor_id, 'Delivered', 'Expired']);
            const [history] = await db.query(`
                SELECT f.*, d.remaining_quantity, d.predicted_surplus, d.status_color, e.event_name, r.receipt_code
                FROM ${tableName} f
                LEFT JOIN donation_details d ON f.id = d.donation_id
                LEFT JOIN food_events e ON d.event_id = e.id
                LEFT JOIN donation_receipts r ON f.id = r.donation_id
                WHERE f.donor_id = ?
                ORDER BY f.created_at DESC
                LIMIT 20
            `, [donor_id]);
            const [ngoParticipation] = await db.query(`
                SELECT COUNT(DISTINCT t.ngo_id) as total
                FROM ${tableName} f
                JOIN tasks t ON f.id = t.food_id
                WHERE f.donor_id = ? AND t.ngo_id IS NOT NULL
            `, [donor_id]);
            const [weeklySeries] = await db.query(`
                SELECT DATE(created_at) as day, COALESCE(SUM(quantity + 0), 0) as total
                FROM ${tableName}
                WHERE donor_id = ? AND created_at >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
                GROUP BY DATE(created_at)
                ORDER BY day ASC
            `, [donor_id]);

            const totalFoodSaved = Number(totalSaved?.[0]?.total || 0);
            const peopleServed = Math.round(totalFoodSaved * 2);

            return {
                totalFoodSaved,
                activeDonations,
                history,
                ngoParticipationCount: Number(ngoParticipation?.[0]?.total || 0),
                peopleServed,
                co2Reduced: Number((totalFoodSaved * 2.5).toFixed(1)),
                weeklySeries,
            };
        }

        const [totalSaved] = await db.query(
            `SELECT SUM(quantity) as total FROM ${tableName} WHERE donor_id = ? AND status = ?`,
            [donor_id, 'Completed']
        );
        const [activeDonations] = await db.query(
            `SELECT * FROM ${tableName} WHERE donor_id = ? AND status IN ('Available', 'Accepted', 'In Progress')`,
            [donor_id]
        );
        const mappedActive = activeDonations.map(mapLegacyDonationToMa);
        return {
            totalFoodSaved: totalSaved?.[0]?.total || 0,
            activeDonations: mappedActive,
            history: mappedActive,
            ngoParticipationCount: 0,
            peopleServed: Math.round((totalSaved?.[0]?.total || 0) * 2),
            co2Reduced: Number((((totalSaved?.[0]?.total || 0) * 2.5)).toFixed(1)),
            weeklySeries: [],
        };
    }

    async getAvailable() {
        await ensureSupportTables();
        const { name: tableName, kind } = await resolveDonationTable();
        const userNameCol = await resolveUserNameColumn();

        if (kind === 'ma') {
            const hasTasks = await resolveHasTasksTable();
            const leftJoinTasks = hasTasks ? 'LEFT JOIN tasks t ON f.id = t.food_id' : '';
            const taskCondition = hasTasks ? 'AND t.id IS NULL' : '';

            const [rows] = await db.query(`
                SELECT f.*, u.${userNameCol} as donor_name, d.remaining_quantity, d.predicted_surplus, d.status_color, e.event_name
                FROM ${tableName} f
                JOIN users u ON f.donor_id = u.id
                LEFT JOIN donation_details d ON f.id = d.donation_id
                LEFT JOIN food_events e ON d.event_id = e.id
                ${leftJoinTasks}
                WHERE f.status = ?
                ${taskCondition}
                AND f.expiry_time > NOW()
                ORDER BY f.created_at DESC
            `, ['Waiting for Pickup']);
            return rows;
        }

        const [rows] = await db.query(`
            SELECT d.*, u.${userNameCol} as donor_name
            FROM ${tableName} d
            JOIN users u ON d.donor_id = u.id
            WHERE d.status = 'Available'
            ORDER BY d.created_at DESC
        `);
        return rows.map(mapLegacyDonationToMa);
    }

    async getById(id) {
        await ensureSupportTables();
        const { name: tableName, kind } = await resolveDonationTable();
        const [rows] = await db.query(`SELECT * FROM ${tableName} WHERE id = ?`, [id]);
        if (!rows[0]) return null;
        if (kind !== 'ma') return mapLegacyDonationToMa(rows[0]);

        const [details] = await db.query(`
            SELECT
                d.event_id,
                d.remaining_quantity,
                d.prepared_servings,
                d.expected_attendees,
                d.actual_consumption,
                d.predicted_surplus,
                d.manual_surplus_marked,
                d.threshold_triggered,
                d.storage_condition,
                d.status_color,
                d.last_inventory_update,
                e.event_name,
                e.event_date,
                e.event_time,
                e.event_location
            FROM donation_details d
            LEFT JOIN food_events e ON d.event_id = e.id
            WHERE d.donation_id = ?
        `, [id]);
        const [verification] = await db.query(
            'SELECT qr_token, delivery_otp, otp_verified, verified_at FROM donation_verification WHERE donation_id = ?',
            [id]
        );

        return {
            ...rows[0],
            ...(details[0] || {}),
            verification: verification[0] || null,
        };
    }

    async updateInventory(donationId, donorId, remainingQuantity) {
        await ensureSupportTables();
        const donation = await this.getById(donationId);
        if (!donation || Number(donation.donor_id) !== Number(donorId)) {
            throw new Error('Donation not found');
        }

        await db.query(
            'UPDATE donation_details SET remaining_quantity = ?, last_inventory_update = CURRENT_TIMESTAMP WHERE donation_id = ?',
            [remainingQuantity, donationId]
        );

        return this.getById(donationId);
    }

    async saveSafetyCheck(donationId, safetyData) {
        await ensureSupportTables();
        const {
            food_type,
            packaging_type,
            reheated,
            reheated_count,
            smell_condition,
            quality_score,
            safety_status,
            reasons,
            ai_flags,
        } = safetyData;

        await db.query(`
            INSERT INTO food_safety_checks
                (donation_id, food_type, packaging_type, reheated, reheated_count, smell_condition, quality_score, safety_status, reasons, ai_flags)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE
                food_type = VALUES(food_type),
                packaging_type = VALUES(packaging_type),
                reheated = VALUES(reheated),
                reheated_count = VALUES(reheated_count),
                smell_condition = VALUES(smell_condition),
                quality_score = VALUES(quality_score),
                safety_status = VALUES(safety_status),
                reasons = VALUES(reasons),
                ai_flags = VALUES(ai_flags)
        `, [
            donationId,
            food_type ?? null,
            packaging_type ?? null,
            reheated ? 1 : 0,
            reheated_count ?? 0,
            smell_condition ?? null,
            quality_score ?? 100,
            safety_status ?? null,
            JSON.stringify(reasons ?? []),
            JSON.stringify(ai_flags ?? []),
        ]);
    }

    async getSafetyCheck(donationId) {
        await ensureSupportTables();
        const [rows] = await db.query('SELECT * FROM food_safety_checks WHERE donation_id = ?', [donationId]);
        if (!rows[0]) return null;
        const row = rows[0];
        return {
            ...row,
            reasons: row.reasons ? JSON.parse(row.reasons) : [],
            ai_flags: row.ai_flags ? JSON.parse(row.ai_flags) : [],
        };
    }

    async getAnalytics(donorId) {
        const stats = await this.getStats(donorId);
        return {
            totalFoodSaved: stats.totalFoodSaved,
            peopleServed: stats.peopleServed,
            ngoParticipationCount: stats.ngoParticipationCount,
            co2Reduced: stats.co2Reduced,
            weeklySeries: stats.weeklySeries,
            monthlyReport: {
                activeDonations: stats.activeDonations.length,
                historyCount: stats.history.length,
            }
        };
    }

    async getVerification(donationId) {
        await ensureSupportTables();
        const [rows] = await db.query(
            'SELECT qr_token, delivery_otp, otp_verified, verified_at FROM donation_verification WHERE donation_id = ?',
            [donationId]
        );
        return rows[0] || null;
    }

    async verifyDelivery(donationId, otp) {
        await ensureSupportTables();
        const [rows] = await db.query(
            'SELECT * FROM donation_verification WHERE donation_id = ?',
            [donationId]
        );
        if (!rows[0]) throw new Error('Verification details not found');
        if (String(rows[0].delivery_otp) !== String(otp)) {
            throw new Error('Invalid OTP');
        }

        await db.query(
            'UPDATE donation_verification SET otp_verified = 1, verified_at = ? WHERE donation_id = ?',
            [new Date(), donationId]
        );

        return this.getVerification(donationId);
    }

    async verifyQrToken(qrToken) {
        await ensureSupportTables();
        const [rows] = await db.query(
            'SELECT donation_id, qr_token, delivery_otp, otp_verified, verified_at FROM donation_verification WHERE qr_token = ?',
            [qrToken]
        );
        if (!rows[0]) throw new Error('QR token not found');
        return rows[0];
    }

    async getReceipt(donationId) {
        await ensureSupportTables();
        const donation = await this.getById(donationId);
        if (!donation) throw new Error('Donation not found');

        const [rows] = await db.query(
            'SELECT * FROM donation_receipts WHERE donation_id = ?',
            [donationId]
        );

        if (!rows[0] && donation.status === 'Delivered') {
            const receiptCode = createToken('RCPT').toUpperCase();
            await db.query(
                'INSERT INTO donation_receipts (donation_id, receipt_code, recipient_name, delivery_confirmed_by, notes) VALUES (?, ?, ?, ?, ?)',
                [
                    donationId,
                    receiptCode,
                    donation.event_name || 'Receiving NGO',
                    donation.donor_name || 'System',
                    'Auto-generated delivery receipt',
                ]
            );
        }

        const [receiptRows] = await db.query(
            'SELECT * FROM donation_receipts WHERE donation_id = ?',
            [donationId]
        );

        return {
            donation,
            receipt: receiptRows[0] || null,
        };
    }
}

module.exports = new FoodRepository();
