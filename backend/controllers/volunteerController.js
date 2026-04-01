const volunteerService = require('../services/volunteerService');

exports.getAvailableTasks = async (req, res) => {
    try {
        const tasks = await volunteerService.getAvailableTasks(req.user.id);
        res.json(tasks);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.acceptTask = async (req, res) => {
    try {
        const { taskId } = req.body;
        const volunteerId = req.user.id;
        const taskLogId = await volunteerService.acceptTask(taskId, volunteerId);
        res.status(201).json({ message: 'Task accepted successfully', taskLogId });
    } catch (error) {
        const status = error.message === 'Task no longer available' ? 400 : 500;
        res.status(status).json({ message: error.message });
    }
};

exports.updateTaskStatus = async (req, res) => {
    try {
        const { taskId, status, latitude, longitude, eta } = req.body;
        const hasLocation = latitude !== undefined && longitude !== undefined;
        await volunteerService.updateTaskStatus(
            taskId,
            status,
            hasLocation ? { latitude, longitude, eta } : null
        );
        res.json({ message: 'Task status updated' });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.updateAvailability = async (req, res) => {
    try {
        const volunteerRepository = require('../repositories/volunteerRepository');
        const volunteer = await volunteerRepository.updateAvailability(
            req.user.id,
            req.body.availability,
            req.body.latitude,
            req.body.longitude
        );
        res.json({ message: 'Volunteer availability updated', volunteer });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.rejectTask = async (req, res) => {
    try {
        const { taskId } = req.body;
        await volunteerService.rejectTask(taskId, req.user.id);
        res.json({ message: 'Task rejected successfully' });
    } catch (error) {
        const status = error.message === 'Task no longer available' ? 400 : 500;
        res.status(status).json({ message: error.message });
    }
};
