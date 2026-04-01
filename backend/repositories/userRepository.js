const db = require('../config/db');

class UserRepository {
    constructor() {
        this._columns = null;
        this._columnsLoadedAt = 0;
        this._roleType = null;
        this._roleTypeLoadedAt = 0;
    }

    async _getColumns() {
        // Cache for a short time to avoid repeated schema queries.
        if (this._columns && (Date.now() - this._columnsLoadedAt) < 30_000) return this._columns;
        const [rows] = await db.query('SHOW COLUMNS FROM users');
        this._columns = rows.map(r => r.Field);
        this._columnsLoadedAt = Date.now();
        return this._columns;
    }

    async _pickNameColumn() {
        const cols = await this._getColumns();
        if (cols.includes('name')) return 'name';
        if (cols.includes('full_name')) return 'full_name';
        return null;
    }

    async _pickPhoneColumn() {
        const cols = await this._getColumns();
        if (cols.includes('phone')) return 'phone';
        if (cols.includes('contact_number')) return 'contact_number';
        return null;
    }

    async _pickPasswordColumn() {
        const cols = await this._getColumns();
        if (cols.includes('password')) return 'password';
        if (cols.includes('password_hash')) return 'password_hash';
        return null;
    }

    async _getRoleType() {
        if (this._roleType && (Date.now() - this._roleTypeLoadedAt) < 30_000) return this._roleType;
        const [rows] = await db.query("SHOW COLUMNS FROM users LIKE 'role'");
        this._roleType = rows?.[0]?.Type || '';
        this._roleTypeLoadedAt = Date.now();
        return this._roleType;
    }

    _clearSchemaCache() {
        this._columns = null;
        this._columnsLoadedAt = 0;
        this._roleType = null;
        this._roleTypeLoadedAt = 0;
    }

    toAppRole(role) {
        const lower = String(role || '').trim().toLowerCase();
        if (lower === 'organizer') return 'Donor';
        if (lower === 'volunteer') return 'Volunteer';
        if (lower === 'ngo') return 'NGO';
        if (lower === 'admin') return 'Admin';
        if (lower === 'donor') return 'Donor';
        return role || 'Donor';
    }

    async _ensureRoleColumnSupportsAppRoles() {
        const type = String(await this._getRoleType()).toLowerCase();
        const alreadyModern =
            type.includes("'donor'") &&
            type.includes("'volunteer'") &&
            type.includes("'ngo'") &&
            type.includes("'admin'");

        if (alreadyModern || !type.includes('organizer')) {
            return;
        }

        await db.query('ALTER TABLE users MODIFY COLUMN role VARCHAR(20) NOT NULL');
        await db.query(`
            UPDATE users
            SET role = CASE LOWER(role)
                WHEN 'organizer' THEN 'Donor'
                WHEN 'ngo' THEN 'NGO'
                WHEN 'admin' THEN 'Admin'
                ELSE 'Donor'
            END
        `);
        await db.query("ALTER TABLE users MODIFY COLUMN role ENUM('Donor', 'Volunteer', 'NGO', 'Admin') NOT NULL");
        this._clearSchemaCache();
    }

    async normalizeRole(role) {
        const raw = String(role || '').trim();
        const lower = raw.toLowerCase();
        await this._ensureRoleColumnSupportsAppRoles();
        if (lower === 'donor') return 'Donor';
        if (lower === 'volunteer') return 'Volunteer';
        if (lower === 'ngo') return 'NGO';
        if (lower === 'admin') return 'Admin';
        return this.toAppRole(raw);
    }

    async findByEmail(email) {
        const [rows] = await db.query('SELECT * FROM users WHERE email = ?', [email]);
        return rows[0];
    }

    async findByEmailOrPhone(identifier) {
        const phoneCol = await this._pickPhoneColumn();
        if (phoneCol) {
            const [rows] = await db.query(
                `SELECT * FROM users WHERE email = ? OR ${phoneCol} = ? LIMIT 1`,
                [identifier, identifier]
            );
            return rows[0];
        }
        return this.findByEmail(identifier);
    }

    async findByPhone(phone) {
        const phoneCol = await this._pickPhoneColumn();
        if (!phoneCol) throw new Error('Users table has no phone/contact_number column');
        const [rows] = await db.query(`SELECT * FROM users WHERE ${phoneCol} = ?`, [phone]);
        return rows[0];
    }

    async create(userData) {
        const { name, email, phone, password, role } = userData;

        const nameCol = await this._pickNameColumn();
        const phoneCol = await this._pickPhoneColumn();
        const passCol = await this._pickPasswordColumn();

        if (!nameCol) throw new Error('Users table has no name/full_name column');
        if (!phoneCol) throw new Error('Users table has no phone/contact_number column');
        if (!passCol) throw new Error('Users table has no password/password_hash column');

        const cols = [nameCol, 'email', phoneCol, passCol, 'role'];
        const placeholders = cols.map(() => '?').join(', ');
        const normalizedRole = await this.normalizeRole(role);
        const values = [name, email, phone, password, normalizedRole];

        const [result] = await db.query(
            `INSERT INTO users (${cols.join(', ')}) VALUES (${placeholders})`,
            values
        );
        return result.insertId;
    }

    async findById(id) {
        const nameCol = await this._pickNameColumn();
        const phoneCol = await this._pickPhoneColumn();
        const safeNameCol = nameCol ? nameCol : 'id';
        const safePhoneCol = phoneCol ? `${phoneCol} as phone` : "'' as phone";
        const [rows] = await db.query(
            `SELECT id, ${safeNameCol} as name, email, ${safePhoneCol}, role, created_at FROM users WHERE id = ?`,
            [id]
        );
        return rows[0];
    }
}

module.exports = new UserRepository();
