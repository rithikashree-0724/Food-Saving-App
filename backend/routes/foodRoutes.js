const express = require('express');
const router = express.Router();
const foodController = require('../controllers/foodController');
const auth = require('../middleware/auth');
const requireRole = require('../middleware/requireRole');

router.post('/add', auth, requireRole('Donor', 'Admin'), foodController.addFood);
router.get('/donor-stats', auth, requireRole('Donor', 'Admin'), foodController.getDonorStats);
router.get('/analytics', auth, requireRole('Donor', 'Admin'), foodController.getAnalytics);
router.get('/available', auth, foodController.getAllAvailableFood);
router.get('/safety-check/:id', auth, foodController.getDonationSafety);
router.put('/inventory/:id', auth, requireRole('Donor', 'Admin'), foodController.updateInventory);
router.get('/receipt/:id', auth, foodController.getReceipt);
router.get('/verification/:id', auth, foodController.getVerification);
router.post('/verify-delivery/:id', auth, requireRole('Volunteer', 'NGO', 'Admin'), foodController.verifyDelivery);
router.post('/verify-qr', auth, requireRole('Volunteer', 'NGO', 'Admin'), foodController.verifyQrToken);

module.exports = router;
