const adminService = require('../services/adminService');

exports.getDashboard = async (req, res) => {
    try {
        const dashboard = await adminService.getDashboard();
        res.json(dashboard);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.listUsers = async (req, res) => {
    try {
        const users = await adminService.listUsers(req.query);
        res.json(users);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.updateUserRole = async (req, res) => {
    try {
        const result = await adminService.updateUserRole(req.params.id, req.body.role);
        res.json(result);
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

exports.updateUserStatus = async (req, res) => {
    try {
        const result = await adminService.updateUserStatus(req.params.id, req.body.isActive);
        res.json(result);
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};
