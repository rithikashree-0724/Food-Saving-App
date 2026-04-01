const crypto = require('crypto');
const userRepository = require('../repositories/userRepository');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const db = require('../config/db');

class AuthService {
    constructor() {
        this.otpTtlMs = 10 * 60 * 1000;
        this.otpTableEnsured = false;
        this.resetTableEnsured = false;
    }

    _normalizePhone(phone) {
        return String(phone || '').replace(/\D/g, '');
    }

    _generateOtp() {
        return Math.floor(100000 + Math.random() * 900000).toString();
    }

    _buildAuthPayload(user) {
        const role = userRepository.toAppRole(user.role);
        const token = jwt.sign(
            { id: user.id, role },
            process.env.JWT_SECRET,
            { expiresIn: '7d' }
        );

        return {
            token,
            user: {
                id: user.id,
                name: user.name || user.full_name,
                email: user.email,
                phone: user.phone || user.contact_number || '',
                role,
                createdAt: user.created_at || null,
            }
        };
    }

    async _ensureRoleProfile(user) {
        const role = userRepository.toAppRole(user.role);
        if (role === 'NGO') {
            const [rows] = await db.query('SELECT id FROM ngos WHERE user_id = ? LIMIT 1', [user.id]);
            if (!rows[0]) {
                await db.query(
                    'INSERT INTO ngos (user_id, org_name, address, capacity, urgency_level, verified) VALUES (?, ?, ?, ?, ?, ?)',
                    [user.id, user.name || 'New NGO', '', 'Unknown', 'Normal', 0]
                );
            }
        }

        if (role === 'Volunteer') {
            const [rows] = await db.query('SELECT id FROM volunteers WHERE user_id = ? LIMIT 1', [user.id]);
            if (!rows[0]) {
                await db.query(
                    'INSERT INTO volunteers (user_id, availability, current_latitude, current_longitude) VALUES (?, ?, ?, ?)',
                    [user.id, 1, null, null]
                );
            }
        }
    }

    async _ensureOtpTable() {
        if (this.otpTableEnsured) return;
        await db.query(`
            CREATE TABLE IF NOT EXISTS otp_verification (
                id INT AUTO_INCREMENT PRIMARY KEY,
                phone VARCHAR(20) NOT NULL UNIQUE,
                email VARCHAR(255) NOT NULL,
                name VARCHAR(255) NOT NULL,
                password VARCHAR(255) NOT NULL,
                role VARCHAR(50) NOT NULL,
                otp VARCHAR(10) NOT NULL,
                expires_at DATETIME NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);
        this.otpTableEnsured = true;
    }

    async _ensurePasswordResetTable() {
        if (this.resetTableEnsured) return;
        await db.query(`
            CREATE TABLE IF NOT EXISTS password_reset_tokens (
                id INT AUTO_INCREMENT PRIMARY KEY,
                user_id INT NOT NULL,
                email VARCHAR(255) NOT NULL,
                reset_token VARCHAR(128) NOT NULL UNIQUE,
                otp VARCHAR(10) NOT NULL,
                expires_at DATETIME NOT NULL,
                used_at DATETIME NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);
        this.resetTableEnsured = true;
    }

    async register(userData) {
        const { name, email, phone, password } = userData;
        const normalizedPhone = this._normalizePhone(phone);
        const requestedRole = String(userData.role || '').trim().toLowerCase();

        if (!name || !email || !normalizedPhone || !password) {
            throw new Error('Name, email, phone and password are required');
        }
        if (!['donor', 'volunteer', 'ngo'].includes(requestedRole)) {
            throw new Error('Role must be Donor, Volunteer, or NGO');
        }
        if (!String(email).includes('@')) {
            throw new Error('Please enter a valid email address');
        }
        if (normalizedPhone.length < 10) {
            throw new Error('Please enter a valid phone number');
        }
        if (String(password).length < 6) {
            throw new Error('Password must be at least 6 characters');
        }

        const existingEmail = await userRepository.findByEmail(email);
        if (existingEmail) throw new Error('Email already registered');

        const existingPhone = await userRepository.findByPhone(normalizedPhone);
        if (existingPhone) throw new Error('Phone already registered');

        await this._ensureOtpTable();

        const salt = await bcrypt.genSalt(10);
        const hashedPassword = await bcrypt.hash(password, salt);
        const otp = this._generateOtp();
        const expiresAt = Date.now() + this.otpTtlMs;

        await db.query(
            `
            INSERT INTO otp_verification (phone, email, name, password, role, otp, expires_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE
                email = VALUES(email),
                name = VALUES(name),
                password = VALUES(password),
                role = VALUES(role),
                otp = VALUES(otp),
                expires_at = VALUES(expires_at)
            `,
            [
                normalizedPhone,
                email,
                name,
                hashedPassword,
                userRepository.toAppRole(requestedRole),
                otp,
                new Date(expiresAt),
            ]
        );

        return {
            message: 'OTP generated successfully',
            phone: normalizedPhone,
            otp,
            expiresAt: new Date(expiresAt).toISOString(),
        };
    }

    async login(identifier, password) {
        const normalizedIdentifier = String(identifier || '').trim();
        const user = await userRepository.findByEmailOrPhone(normalizedIdentifier);
        if (!user) throw new Error('Invalid credentials');

        const storedHash = user.password || user.password_hash;
        if (!storedHash) throw new Error('User password not found in DB');

        const isMatch = await bcrypt.compare(password, storedHash);
        if (!isMatch) throw new Error('Invalid credentials');

        await this._ensureRoleProfile(user);

        return this._buildAuthPayload(user);
    }

    async verifyOTP(phone, otp) {
        const normalizedPhone = this._normalizePhone(phone);
        await this._ensureOtpTable();
        const [rows] = await db.query(
            'SELECT * FROM otp_verification WHERE phone = ? LIMIT 1',
            [normalizedPhone]
        );
        const pending = rows[0];
        if (!pending) throw new Error('OTP expired. Please register again.');
        if (new Date(pending.expires_at).getTime() <= Date.now()) {
            await db.query('DELETE FROM otp_verification WHERE phone = ?', [normalizedPhone]);
            throw new Error('OTP expired. Please register again.');
        }
        if (String(otp).trim() !== String(pending.otp).trim()) throw new Error('Invalid OTP');

        const userId = await userRepository.create({
            ...pending,
            role: userRepository.toAppRole(pending.role),
        });
        await db.query('DELETE FROM otp_verification WHERE phone = ?', [normalizedPhone]);

        const user = await userRepository.findById(userId);
        if (!user) throw new Error('Registration completed, but user could not be loaded');

        await this._ensureRoleProfile(user);

        return this._buildAuthPayload({
            ...user,
            phone: normalizedPhone,
        });
    }

    async resendOTP(phone) {
        const normalizedPhone = this._normalizePhone(phone);
        await this._ensureOtpTable();
        const [rows] = await db.query(
            'SELECT * FROM otp_verification WHERE phone = ? LIMIT 1',
            [normalizedPhone]
        );
        const pending = rows[0];
        if (!pending) throw new Error('No pending registration found for this phone');

        const otp = this._generateOtp();
        const expiresAt = Date.now() + this.otpTtlMs;
        await db.query(
            'UPDATE otp_verification SET otp = ?, expires_at = ? WHERE phone = ?',
            [otp, new Date(expiresAt), normalizedPhone]
        );

        return {
            message: 'OTP resent successfully',
            phone: normalizedPhone,
            otp,
            expiresAt: new Date(expiresAt).toISOString(),
        };
    }

    async forgotPassword(email) {
        await this._ensurePasswordResetTable();
        const user = await userRepository.findByEmail(email);
        if (!user) throw new Error('Email not found');

        const otp = this._generateOtp();
        const resetToken = crypto.randomBytes(24).toString('hex');
        const expiresAt = new Date(Date.now() + this.otpTtlMs);

        await db.query(
            `
            INSERT INTO password_reset_tokens (user_id, email, reset_token, otp, expires_at)
            VALUES (?, ?, ?, ?, ?)
            `,
            [user.id, email, resetToken, otp, expiresAt]
        );

        return {
            message: 'Password reset instructions sent to ' + email,
            resetToken,
            otp,
            expiresAt: expiresAt.toISOString(),
        };
    }

    async resetPassword({ email, resetToken, otp, newPassword }) {
        await this._ensurePasswordResetTable();
        if (!email || !resetToken || !otp || !newPassword) {
            throw new Error('Email, reset token, OTP and new password are required');
        }

        const [rows] = await db.query(
            `
            SELECT * FROM password_reset_tokens
            WHERE email = ? AND reset_token = ? AND used_at IS NULL
            ORDER BY created_at DESC
            LIMIT 1
            `,
            [email, resetToken]
        );
        const record = rows[0];
        if (!record) throw new Error('Reset request not found');
        if (new Date(record.expires_at).getTime() <= Date.now()) {
            throw new Error('Reset token expired');
        }
        if (String(record.otp).trim() !== String(otp).trim()) {
            throw new Error('Invalid OTP');
        }

        const salt = await bcrypt.genSalt(10);
        const hashedPassword = await bcrypt.hash(newPassword, salt);
        const passwordColumn = await userRepository._pickPasswordColumn();
        if (!passwordColumn) throw new Error('Users table has no password column');

        await db.query(
            `UPDATE users SET ${passwordColumn} = ? WHERE id = ?`,
            [hashedPassword, record.user_id]
        );
        await db.query(
            'UPDATE password_reset_tokens SET used_at = ? WHERE id = ?',
            [new Date(), record.id]
        );

        return { message: 'Password updated successfully' };
    }
}

module.exports = new AuthService();
