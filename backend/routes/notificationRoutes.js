const express = require('express');
const router = express.Router();
const notificationController = require('../controllers/notificationController');
const auth = require('../middleware/auth');

router.get('/', auth, notificationController.getNotifications);
router.put('/:id/read', auth, notificationController.markAsRead);
router.get('/preferences/me', auth, notificationController.getPreferences);
router.put('/preferences/me', auth, notificationController.updatePreferences);
router.post('/pickup-reminder', auth, notificationController.createPickupReminder);
router.post('/device-token', auth, notificationController.registerDeviceToken);
router.delete('/device-token', auth, notificationController.removeDeviceToken);

module.exports = router;
