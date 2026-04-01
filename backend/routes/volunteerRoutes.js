const express = require('express');
const router = express.Router();
const volunteerController = require('../controllers/volunteerController');
const auth = require('../middleware/auth');
const requireRole = require('../middleware/requireRole');

router.get('/tasks', auth, requireRole('Volunteer', 'Admin'), volunteerController.getAvailableTasks);
router.post('/accept-task', auth, requireRole('Volunteer', 'Admin'), volunteerController.acceptTask);
router.post('/reject-task', auth, requireRole('Volunteer', 'Admin'), volunteerController.rejectTask);
router.post('/update-status', auth, requireRole('Volunteer', 'Admin'), volunteerController.updateTaskStatus);
router.put('/availability', auth, requireRole('Volunteer', 'Admin'), volunteerController.updateAvailability);

module.exports = router;
