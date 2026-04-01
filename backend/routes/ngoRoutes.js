const express = require('express');
const router = express.Router();
const ngoController = require('../controllers/ngoController');
const auth = require('../middleware/auth');
const requireRole = require('../middleware/requireRole');

router.get('/dashboard', auth, requireRole('NGO', 'Admin'), ngoController.getDashboard);
router.get('/profile', auth, requireRole('NGO', 'Admin'), ngoController.getProfile);
router.put('/profile', auth, requireRole('NGO', 'Admin'), ngoController.updateProfile);
router.post('/request', auth, requireRole('NGO', 'Admin'), ngoController.requestFood);
router.post('/confirm-delivery', auth, requireRole('NGO', 'Admin'), ngoController.confirmDelivery);

module.exports = router;
