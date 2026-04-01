const notificationService = require('../services/notificationService');

exports.getNotifications = async (req, res) => {
    try {
        const notifications = await notificationService.getByUser(req.user.id);
        res.json(notifications);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.markAsRead = async (req, res) => {
    try {
        await notificationService.markAsRead(req.params.id, req.user.id);
        res.json({ message: 'Notification marked as read' });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.getPreferences = async (req, res) => {
    try {
        const preferences = await notificationService.getPreferences(req.user.id);
        res.json(preferences);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.updatePreferences = async (req, res) => {
    try {
        const preferences = await notificationService.updatePreferences(req.user.id, req.body);
        res.json({ message: 'Notification preferences updated', preferences });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.registerDeviceToken = async (req, res) => {
    try {
        const { token, platform } = req.body;
        await notificationService.registerDeviceToken(req.user.id, token, platform || 'android');
        res.json({ message: 'Device token registered successfully' });
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

exports.removeDeviceToken = async (req, res) => {
    try {
        const { token } = req.body;
        await notificationService.removeDeviceToken(req.user.id, token);
        res.json({ message: 'Device token removed successfully' });
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

exports.createPickupReminder = async (req, res) => {
    try {
        const ngoName = String(req.body?.ngoName || 'NGO partner').trim();
        const message = `Pickup reminder saved for ${ngoName}. We will alert you before the pickup window.`;
        const id = await notificationService.create(req.user.id, message, 'pickup_reminder');
        res.status(201).json({ message: 'Pickup reminder created', id });
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};
