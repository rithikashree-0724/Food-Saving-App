const db = require('../config/db');
const notificationService = require('../services/notificationService');

class NgoRepository {
    constructor() {
        this.columnsEnsured = false;
    }

    async _ensureProfileColumns() {
        if (this.columnsEnsured) return;
        const [rows] = await db.query('SHOW COLUMNS FROM ngos');
        const cols = new Set(rows.map((r) => r.Field));

        if (!cols.has('operating_hours')) {
            await db.query("ALTER TABLE ngos ADD COLUMN operating_hours VARCHAR(120) DEFAULT '09:00-18:00'");
        }
        if (!cols.has('auto_accept_requests')) {
            await db.query('ALTER TABLE ngos ADD COLUMN auto_accept_requests TINYINT(1) DEFAULT 0');
        }
        if (!cols.has('min_capacity_alert')) {
            await db.query('ALTER TABLE ngos ADD COLUMN min_capacity_alert INT DEFAULT 50');
        }
        if (!cols.has('contact_email')) {
            await db.query('ALTER TABLE ngos ADD COLUMN contact_email VARCHAR(255) DEFAULT NULL');
        }
        if (!cols.has('contact_phone')) {
            await db.query('ALTER TABLE ngos ADD COLUMN contact_phone VARCHAR(20) DEFAULT NULL');
        }

        this.columnsEnsured = true;
    }

    async findByUserId(userId) {
        await this._ensureProfileColumns();
        const [rows] = await db.execute('SELECT * FROM ngos WHERE user_id = ?', [userId]);
        return rows[0];
    }

    async createRequest(ngoId, foodId) {
        const [result] = await db.execute(
            'INSERT INTO tasks (food_id, ngo_id, status) VALUES (?, ?, ?)',
            [foodId, ngoId, 'Assigned']
        );

        await db.execute('UPDATE food_donations SET status = ? WHERE id = ?', ['Waiting for Pickup', foodId]);
        const [foods] = await db.execute('SELECT donor_id, item_name FROM food_donations WHERE id = ?', [foodId]);
        const food = foods[0];
        if (food?.donor_id) {
            await notificationService.create(
                food.donor_id,
                `An NGO requested ${food.item_name}. Waiting for volunteer pickup.`,
                'ngo_request'
            );
        }

        return result.insertId;
    }

    async getHistory(ngoId) {
        const [rows] = await db.execute(`
            SELECT f.*, t.id as task_id, t.status as task_status, t.completed_at 
            FROM food_donations f
            JOIN tasks t ON f.id = t.food_id
            WHERE t.ngo_id = ?
            ORDER BY t.assigned_at DESC
        `, [ngoId]);
        return rows;
    }

    async confirmDelivery(taskId) {
        const connection = await db.getConnection();
        try {
            await connection.beginTransaction();

            const [tasks] = await connection.query('SELECT food_id FROM tasks WHERE id = ?', [taskId]);
            if (tasks.length === 0) throw new Error('Task not found');
            const foodId = tasks[0].food_id;

            await connection.query(
                'UPDATE tasks SET status = ?, completed_at = ? WHERE id = ?',
                ['Delivered', new Date(), taskId]
            );
            await connection.query(
                'UPDATE food_donations SET status = ? WHERE id = ?',
                ['Delivered', foodId]
            );
            const [foods] = await connection.query(
                'SELECT donor_id, item_name FROM food_donations WHERE id = ?',
                [foodId]
            );

            await connection.commit();

            const socketManager = require('../utils/socketManager');
            socketManager.emitStatusUpdate(foodId, 'Delivered');
            const food = foods[0];
            if (food?.donor_id) {
                await notificationService.create(
                    food.donor_id,
                    `${food.item_name} was delivered successfully.`,
                    'delivered'
                );
            }

            return true;
        } catch (error) {
            await connection.rollback();
            throw error;
        } finally {
            connection.release();
        }
    }

    async ensureProfile(userId) {
        await this._ensureProfileColumns();
        let ngo = await this.findByUserId(userId);
        if (ngo) return ngo;

        const [users] = await db.execute('SELECT id, name FROM users WHERE id = ? LIMIT 1', [userId]);
        const user = users[0];
        if (!user) throw new Error('User not found');

        await db.execute(
            `INSERT INTO ngos (
                user_id, org_name, address, capacity, urgency_level, verified,
                operating_hours, auto_accept_requests, min_capacity_alert, contact_email, contact_phone
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [userId, user.name || 'New NGO', '', 'Unknown', 'Normal', 0, '09:00-18:00', 0, 50, null, null]
        );
        ngo = await this.findByUserId(userId);
        return ngo;
    }

    async updateProfile(userId, profile) {
        await this._ensureProfileColumns();
        const ngo = await this.ensureProfile(userId);
        const orgName = String(profile.org_name || ngo.org_name || '').trim();
        const address = String(profile.address || '').trim();
        const capacity = String(profile.capacity || '').trim();
        const urgency = String(profile.urgency_level || ngo.urgency_level || 'Normal').trim();
        const latitude = profile.latitude === null || profile.latitude === undefined ? ngo.latitude : profile.latitude;
        const longitude = profile.longitude === null || profile.longitude === undefined ? ngo.longitude : profile.longitude;
        const operatingHours = String(profile.operating_hours || ngo.operating_hours || '09:00-18:00').trim();
        const autoAccept = profile.auto_accept_requests === null || profile.auto_accept_requests === undefined
            ? (ngo.auto_accept_requests ? 1 : 0)
            : (profile.auto_accept_requests ? 1 : 0);
        const minCapacityAlert = profile.min_capacity_alert === null || profile.min_capacity_alert === undefined
            ? Number(ngo.min_capacity_alert || 50)
            : Number(profile.min_capacity_alert || 50);
        const contactEmail = String(profile.contact_email || ngo.contact_email || '').trim() || null;
        const contactPhone = String(profile.contact_phone || ngo.contact_phone || '').trim() || null;

        await db.execute(
            `
            UPDATE ngos
            SET org_name = ?,
                address = ?,
                capacity = ?,
                urgency_level = ?,
                latitude = ?,
                longitude = ?,
                operating_hours = ?,
                auto_accept_requests = ?,
                min_capacity_alert = ?,
                contact_email = ?,
                contact_phone = ?
            WHERE user_id = ?
            `,
            [
                orgName || 'New NGO',
                address,
                capacity || 'Unknown',
                urgency,
                latitude,
                longitude,
                operatingHours,
                autoAccept,
                minCapacityAlert,
                contactEmail,
                contactPhone,
                userId,
            ]
        );

        return this.findByUserId(userId);
    }
}

module.exports = new NgoRepository();
