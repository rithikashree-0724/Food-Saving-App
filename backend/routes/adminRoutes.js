const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const requireRole = require('../middleware/requireRole');
const adminController = require('../controllers/adminController');

router.get('/dashboard', auth, requireRole('Admin'), adminController.getDashboard);
router.get('/users', auth, requireRole('Admin'), adminController.listUsers);
router.put('/users/:id/role', auth, requireRole('Admin'), adminController.updateUserRole);
router.put('/users/:id/active', auth, requireRole('Admin'), adminController.updateUserStatus);

module.exports = router;
