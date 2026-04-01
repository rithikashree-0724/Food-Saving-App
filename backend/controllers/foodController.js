const foodService = require('../services/foodService');

exports.addFood = async (req, res) => {
    try {
        const result = await foodService.addFood({
            ...req.body,
            donor_id: req.user.id
        });
        res.status(201).json({
            message: result.duplicate ? 'Donation already processed' : 'Food donation added successfully',
            ...result
        });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.getDonorStats = async (req, res) => {
    try {
        const stats = await foodService.getDonorStats(req.user.id);
        res.json(stats);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.getDonationSafety = async (req, res) => {
    try {
        const safetyData = await foodService.getSafetyStatus(req.params.id);
        res.json(safetyData);
    } catch (error) {
        const status = error.message === 'Donation not found' ? 404 : 500;
        res.status(status).json({ message: error.message });
    }
};

exports.getAllAvailableFood = async (req, res) => {
    try {
        const foods = await foodService.getAvailableFood();
        res.json(foods);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.getAnalytics = async (req, res) => {
    try {
        const analytics = await foodService.getAnalytics(req.user.id);
        res.json(analytics);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.updateInventory = async (req, res) => {
    try {
        const result = await foodService.updateInventory(
            req.params.id,
            req.user.id,
            req.body.remainingQuantity
        );
        res.json({ message: 'Inventory updated successfully', donation: result });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.getReceipt = async (req, res) => {
    try {
        const receipt = await foodService.getReceipt(req.params.id);
        res.json(receipt);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.getVerification = async (req, res) => {
    try {
        const verification = await foodService.getVerification(req.params.id);
        res.json(verification);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

exports.verifyDelivery = async (req, res) => {
    try {
        const verification = await foodService.verifyDelivery(req.params.id, req.body.otp);
        res.json({ message: 'Delivery verified successfully', verification });
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

exports.verifyQrToken = async (req, res) => {
    try {
        const verification = await foodService.verifyQrToken(req.body.qrToken);
        res.json(verification);
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};
