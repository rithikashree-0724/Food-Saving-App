const db = require('../config/db');
const socketManager = require('../utils/socketManager');
const { sendPush } = require('../utils/firebaseAdmin');

class NotificationService {
    constructor() {
        this.preferencesEnsured = false;
    }

    async ensurePreferencesTable() {
        if (this.preferencesEnsured) return;
        await db.query(`
            CREATE TABLE IF NOT EXISTS notification_preferences (
                user_id INT PRIMARY KEY,
                push_enabled TINYINT(1) DEFAULT 1,
                email_enabled TINYINT(1) DEFAULT 0,
                sms_enabled TINYINT(1) DEFAULT 0,
                expiry_alerts TINYINT(1) DEFAULT 1,
                pickup_reminders TINYINT(1) DEFAULT 1,
                assignment_alerts TINYINT(1) DEFAULT 1,
                availability_alerts TINYINT(1) DEFAULT 1,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
            )
        `);
        this.preferencesEnsured = true;
    }

    async ensureDeviceTable() {
        await db.query(`
            CREATE TABLE IF NOT EXISTS user_device_tokens (
                id INT AUTO_INCREMENT PRIMARY KEY,
                user_id INT NOT NULL,
                token VARCHAR(512) NOT NULL UNIQUE,
                platform VARCHAR(32) DEFAULT 'android',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
            )
        `);
    }

    async create(userId, message, type) {
        const [result] = await db.execute(
            'INSERT INTO notifications (user_id, message, type) VALUES (?, ?, ?)',
            [userId, message, type]
        );

        const payload = {
            id: result.insertId,
            user_id: userId,
            message,
            type,
            is_read: 0,
            created_at: new Date()
        };

        if (socketManager.io) {
            socketManager.io.to(`user_${userId}`).emit('notification', payload);
        }

        await this.sendPushToUser(userId, {
            title: 'Smart Food Saver',
            body: message,
            data: { type, id: result.insertId },
        });

        return result.insertId;
    }

    async registerDeviceToken(userId, token, platform = 'android') {
        if (!token) throw new Error('FCM token is required');
        await this.ensureDeviceTable();

        await db.query(
            `
            INSERT INTO user_device_tokens (user_id, token, platform)
            VALUES (?, ?, ?)
            ON DUPLICATE KEY UPDATE user_id = VALUES(user_id), platform = VALUES(platform)
            `,
            [userId, token, platform]
        );
    }

    async removeDeviceToken(userId, token) {
        await this.ensureDeviceTable();
        await db.query('DELETE FROM user_device_tokens WHERE user_id = ? AND token = ?', [userId, token]);
    }

    async sendPushToUser(userId, { title, body, data = {} }) {
        await this.ensureDeviceTable();
        const [rows] = await db.query('SELECT token FROM user_device_tokens WHERE user_id = ?', [userId]);
        if (!rows.length) return { sent: 0, failed: 0, skipped: true };

        let sent = 0;
        let failed = 0;
        for (const row of rows) {
            try {
                await sendPush({ token: row.token, title, body, data });
                sent++;
            } catch (error) {
                failed++;
                if (String(error.message || '').toLowerCase().includes('registration-token')) {
                    await db.query('DELETE FROM user_device_tokens WHERE token = ?', [row.token]);
                }
            }
        }

        return { sent, failed, skipped: false };
    }

    async getByUser(userId) {
        const [rows] = await db.execute(
            'SELECT * FROM notifications WHERE user_id = ? ORDER BY created_at DESC LIMIT 50',
            [userId]
        );
        return rows;
    }

    async markAsRead(notificationId, userId) {
        await db.execute(
            'UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?',
            [notificationId, userId]
        );
    }

    async getPreferences(userId) {
        await this.ensurePreferencesTable();
        const [rows] = await db.execute(
            'SELECT * FROM notification_preferences WHERE user_id = ?',
            [userId]
        );
        if (rows[0]) return rows[0];

        await db.execute('INSERT INTO notification_preferences (user_id) VALUES (?)', [userId]);
        const [created] = await db.execute(
            'SELECT * FROM notification_preferences WHERE user_id = ?',
            [userId]
        );
        return created[0];
    }

    async updatePreferences(userId, preferences) {
        await this.ensurePreferencesTable();
        await this.getPreferences(userId);

        await db.execute(`
            UPDATE notification_preferences
            SET push_enabled = ?,
                email_enabled = ?,
                sms_enabled = ?,
                expiry_alerts = ?,
                pickup_reminders = ?,
                assignment_alerts = ?,
                availability_alerts = ?
            WHERE user_id = ?
        `, [
            preferences.push_enabled ? 1 : 0,
            preferences.email_enabled ? 1 : 0,
            preferences.sms_enabled ? 1 : 0,
            preferences.expiry_alerts ? 1 : 0,
            preferences.pickup_reminders ? 1 : 0,
            preferences.assignment_alerts ? 1 : 0,
            preferences.availability_alerts ? 1 : 0,
            userId,
        ]);

        return this.getPreferences(userId);
    }
}

module.exports = new NotificationService();
