const ngoRepository = require('../repositories/ngoRepository');
const foodRepository = require('../repositories/foodRepository');
const db = require('../config/db');

exports.getDashboard = async (req, res) => {
    try {
        let ngo = await ngoRepository.findByUserId(req.user.id);
        if (!ngo) {
            const [users] = await db.query('SELECT id, name FROM users WHERE id = ? LIMIT 1', [req.user.id]);
            const user = users[0];
            if (!user) return res.status(404).json({ message: 'User not found' });

            await db.query(
                'INSERT INTO ngos (user_id, org_name, address, capacity, urgency_level, verified) VALUES (?, ?, ?, ?, ?, ?)',
                [req.user.id, user.name || 'New NGO', '', 'Unknown', 'Normal', 0]
            );
            ngo = await ngoRepository.findByUserId(req.user.id);
        }
        
        const history = await ngoRepository.getHistory(ngo.id);
        const availableFood = await foodRepository.getAvailable();

        res.json({
            ngo,
            history,
            availableFood
        });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.requestFood = async (req, res) => {
    try {
        const { foodId } = req.body;
        const ngo = await ngoRepository.findByUserId(req.user.id);
        if (!ngo) return res.status(404).json({ message: 'NGO profile not found' });

        const requestId = await ngoRepository.createRequest(ngo.id, foodId);
        res.json({ message: 'Request submitted successfully', requestId });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.confirmDelivery = async (req, res) => {
    try {
        const { taskId } = req.body;
        await ngoRepository.confirmDelivery(taskId);
        res.json({ message: 'Delivery confirmed successfully' });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.getProfile = async (req, res) => {
    try {
        const ngo = await ngoRepository.ensureProfile(req.user.id);
        res.json({ ngo });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.updateProfile = async (req, res) => {
    try {
        const ngo = await ngoRepository.updateProfile(req.user.id, req.body || {});
        res.json({ message: 'NGO profile updated successfully', ngo });
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};
