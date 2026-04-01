const db = require('../config/db');

class VolunteerRepository {
    async _ensureRejectionTable() {
        await db.query(`
            CREATE TABLE IF NOT EXISTS volunteer_task_rejections (
                id INT AUTO_INCREMENT PRIMARY KEY,
                volunteer_id INT NOT NULL,
                task_id INT NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                UNIQUE KEY unique_volunteer_task_rejection (volunteer_id, task_id)
            )
        `);
    }

    async findAvailableTasks() {
        // Fallback for legacy callers.
        return this.findAvailableTasksForVolunteer(null);
    }

    async findAvailableTasksForVolunteer(volunteerId) {
        await this._ensureRejectionTable();

        const filterByVolunteer = volunteerId != null;
        const [rows] = await db.query(`
            SELECT f.*, t.id as task_id, u.name as donor_name, n.org_name as ngo_name, n.urgency_level
            FROM food_donations f 
            JOIN tasks t ON f.id = t.food_id
            JOIN users u ON f.donor_id = u.id 
            JOIN ngos n ON t.ngo_id = n.id
            LEFT JOIN volunteer_task_rejections vtr
              ON vtr.task_id = t.id
              ${filterByVolunteer ? 'AND vtr.volunteer_id = ?' : ''}
            WHERE t.status = ? AND t.volunteer_id IS NULL
              ${filterByVolunteer ? 'AND vtr.id IS NULL' : ''}
            ORDER BY
                CASE n.urgency_level
                    WHEN 'Urgent' THEN 1
                    WHEN 'High' THEN 2
                    ELSE 3
                END,
                f.expiry_time ASC
        `, filterByVolunteer ? [volunteerId, 'Assigned'] : ['Assigned']);
        return rows;
    }

    async updateAvailability(userId, availability, latitude = null, longitude = null) {
        const [rows] = await db.query('SELECT id FROM volunteers WHERE user_id = ?', [userId]);
        if (rows[0]) {
            await db.query(
                'UPDATE volunteers SET availability = ?, current_latitude = ?, current_longitude = ? WHERE user_id = ?',
                [availability ? 1 : 0, latitude, longitude, userId]
            );
        } else {
            await db.query(
                'INSERT INTO volunteers (user_id, availability, current_latitude, current_longitude) VALUES (?, ?, ?, ?)',
                [userId, availability ? 1 : 0, latitude, longitude]
            );
        }

        const [updated] = await db.query('SELECT * FROM volunteers WHERE user_id = ?', [userId]);
        return updated[0];
    }

    async acceptTask(taskId, volunteerId) {
        const connection = await db.getConnection();
        try {
            await connection.beginTransaction();
            const [tasks] = await connection.query(
                'SELECT id, food_id FROM tasks WHERE id = ? AND volunteer_id IS NULL FOR UPDATE',
                [taskId]
            );
            if (tasks.length === 0) {
                throw new Error('Task no longer available');
            }
            const foodId = tasks[0].food_id;

            await connection.query(
                'UPDATE food_donations SET status = ? WHERE id = ?',
                ['Volunteer Assigned', foodId]
            );
            await connection.query(
                'UPDATE tasks SET volunteer_id = ?, status = ? WHERE id = ?',
                [volunteerId, 'Accepted', taskId]
            );

            const [foods] = await connection.query(
                'SELECT donor_id, item_name FROM food_donations WHERE id = ?',
                [foodId]
            );

            await connection.commit();
            return {
                taskId,
                foodId,
                donorId: foods[0]?.donor_id,
                itemName: foods[0]?.item_name || 'Donation',
            };
        } catch (error) {
            await connection.rollback();
            throw error;
        } finally {
            connection.release();
        }
    }

    async updateTaskStatus(taskId, status) {
        const connection = await db.getConnection();
        try {
            await connection.beginTransaction();

            await connection.query(
                'UPDATE tasks SET status = ?, completed_at = ? WHERE id = ?',
                [status, status === 'Delivered' ? new Date() : null, taskId]
            );

            const [tasks] = await connection.query('SELECT food_id FROM tasks WHERE id = ?', [taskId]);
            if (tasks.length > 0) {
                let foodStatus = 'Waiting for Pickup';
                if (status === 'Accepted') foodStatus = 'Volunteer Assigned';
                if (status === 'In Transit' || status === 'Picked Up') foodStatus = 'In Transit';
                if (status === 'Delivered') foodStatus = 'Delivered';

                await connection.query(
                    'UPDATE food_donations SET status = ? WHERE id = ?',
                    [foodStatus, tasks[0].food_id]
                );
                const [foods] = await connection.query(
                    'SELECT donor_id, item_name FROM food_donations WHERE id = ?',
                    [tasks[0].food_id]
                );
                await connection.commit();
                return {
                    foodId: tasks[0].food_id,
                    donorId: foods[0]?.donor_id,
                    itemName: foods[0]?.item_name || 'Donation',
                };
            }

            await connection.commit();
            return null;
        } catch (error) {
            await connection.rollback();
            throw error;
        } finally {
            connection.release();
        }
    }

    async rejectTask(taskId, volunteerId) {
        await this._ensureRejectionTable();
        const [tasks] = await db.query(
            'SELECT id FROM tasks WHERE id = ? AND status = ? AND volunteer_id IS NULL',
            [taskId, 'Assigned']
        );
        if (!tasks.length) {
            throw new Error('Task no longer available');
        }

        await db.query(
            `
            INSERT INTO volunteer_task_rejections (volunteer_id, task_id)
            VALUES (?, ?)
            ON DUPLICATE KEY UPDATE created_at = CURRENT_TIMESTAMP
            `,
            [volunteerId, taskId]
        );

        return true;
    }
}

module.exports = new VolunteerRepository();
