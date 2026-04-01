const volunteerRepository = require('../repositories/volunteerRepository');
const socketManager = require('../utils/socketManager');
const notificationService = require('./notificationService');

class VolunteerService {
    async getAvailableTasks(volunteerId) {
        return await volunteerRepository.findAvailableTasksForVolunteer(volunteerId);
    }

    async acceptTask(taskId, volunteerId) {
        const taskData = await volunteerRepository.acceptTask(taskId, volunteerId);
        socketManager.emitStatusUpdate(taskData.foodId, 'Volunteer Assigned');
        if (taskData.donorId) {
            await notificationService.create(
                taskData.donorId,
                `A volunteer accepted pickup for ${taskData.itemName}.`,
                'task_accepted'
            );
        }
        return taskData.taskId;
    }

    async updateTaskStatus(taskId, status, locationData = null) {
        const taskData = await volunteerRepository.updateTaskStatus(taskId, status);

        if (taskData?.foodId) {
            socketManager.emitStatusUpdate(taskData.foodId, status);

            if (taskData.donorId) {
                await notificationService.create(
                    taskData.donorId,
                    `${taskData.itemName} status updated to ${status}.`,
                    'task_status'
                );
            }

            if (status === 'Picked Up') {
                const gpsSimulator = require('../utils/gpsSimulator');
                gpsSimulator.startSimulation(taskData.foodId, 12.9716, 77.5946, 12.9352, 77.6245);
            }

            if (locationData) {
                socketManager.emitLocationUpdate(taskData.foodId, locationData);
            }
        }
    }

    async rejectTask(taskId, volunteerId) {
        await volunteerRepository.rejectTask(taskId, volunteerId);
    }
}

module.exports = new VolunteerService();
