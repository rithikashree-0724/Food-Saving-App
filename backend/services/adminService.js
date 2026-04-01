const db = require('../config/db');

class AdminService {
    constructor() {
        this.userColumnsEnsured = false;
    }

    async ensureUserColumns() {
        if (this.userColumnsEnsured) return;
        const [columns] = await db.query('SHOW COLUMNS FROM users');
        const names = columns.map((c) => c.Field);
        if (!names.includes('is_active')) {
            await db.query('ALTER TABLE users ADD COLUMN is_active TINYINT(1) DEFAULT 1');
        }
        this.userColumnsEnsured = true;
    }

    async getDashboard() {
        await this.ensureUserColumns();
        const [[users]] = await db.query('SELECT COUNT(*) as total FROM users');
        const [[donations]] = await db.query('SELECT COUNT(*) as total FROM food_donations');
        const [[delivered]] = await db.query("SELECT COUNT(*) as total FROM food_donations WHERE status = 'Delivered'");
        const [[ngos]] = await db.query('SELECT COUNT(*) as total FROM ngos');
        const [[volunteers]] = await db.query('SELECT COUNT(*) as total FROM volunteers');
        const [recentUsers] = await db.query('SELECT id, name, email, role, is_active, created_at FROM users ORDER BY created_at DESC LIMIT 10');
        const [recentDonations] = await db.query(`
            SELECT id, item_name, category, quantity, status, created_at
            FROM food_donations
            ORDER BY created_at DESC
            LIMIT 10
        `);

        return {
            totals: {
                users: users.total,
                donations: donations.total,
                delivered: delivered.total,
                ngos: ngos.total,
                volunteers: volunteers.total,
            },
            recentUsers,
            recentDonations,
        };
    }

    async listUsers({ q = '', role = '', active = '' }) {
        await this.ensureUserColumns();
        const conditions = [];
        const params = [];
        if (q) {
            conditions.push('(name LIKE ? OR email LIKE ?)');
            params.push(`%${q}%`, `%${q}%`);
        }
        if (role) {
            conditions.push('role = ?');
            params.push(role);
        }
        if (active !== '') {
            conditions.push('is_active = ?');
            params.push(Number(active) ? 1 : 0);
        }

        const whereClause = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
        const [rows] = await db.query(
            `SELECT id, name, email, role, is_active, created_at FROM users ${whereClause} ORDER BY created_at DESC`,
            params
        );
        return rows;
    }

    async updateUserRole(userId, role) {
        await this.ensureUserColumns();
        if (!role) throw new Error('Role is required');
        await db.query('UPDATE users SET role = ? WHERE id = ?', [role, userId]);
        const [rows] = await db.query('SELECT id, name, email, role, is_active FROM users WHERE id = ?', [userId]);
        return { message: 'Role updated', user: rows[0] };
    }

    async updateUserStatus(userId, isActive) {
        await this.ensureUserColumns();
        const value = isActive ? 1 : 0;
        await db.query('UPDATE users SET is_active = ? WHERE id = ?', [value, userId]);
        const [rows] = await db.query('SELECT id, name, email, role, is_active FROM users WHERE id = ?', [userId]);
        return { message: 'User status updated', user: rows[0] };
    }
}

module.exports = new AdminService();
