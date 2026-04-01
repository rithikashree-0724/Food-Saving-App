const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const foodRepository = require('../repositories/foodRepository');
const { calculateFreshnessIndex, getSafetyStatus } = require('../utils/safetyAlgorithm');

class FoodService {
    calculateExpiry(foodType, cookedTime, storageType = 'Room Temp') {
        const cooked = new Date(cookedTime);
        let hoursToAdd = 4;

        switch (String(foodType || '').toLowerCase()) {
            case 'rice': hoursToAdd = 4; break;
            case 'biryani': hoursToAdd = 6; break;
            case 'sweets': hoursToAdd = 24; break;
            case 'curry': hoursToAdd = 5; break;
            case 'bread': hoursToAdd = 8; break;
            case 'snacks': hoursToAdd = 6; break;
            default: hoursToAdd = 4;
        }

        if (storageType === 'Refrigerated') hoursToAdd *= 2;
        if (storageType === 'Packed') hoursToAdd += 2;

        return new Date(cooked.getTime() + hoursToAdd * 60 * 60 * 1000);
    }

    calculateSurplusPrediction(foodData) {
        const preparedServings = Number(foodData.prepared_servings || 0);
        const expectedAttendees = Number(foodData.expected_attendees || 0);
        const actualConsumption = Number(foodData.actual_consumption || 0);
        const threshold = Math.max(5, Math.round(expectedAttendees * 0.1));

        const expectedConsumption = actualConsumption > 0
            ? actualConsumption
            : Math.round(expectedAttendees * 0.85);
        const predictedSurplus = Math.max(0, preparedServings - expectedConsumption);
        const manualSurplusMarked = Boolean(foodData.manual_surplus_marked);
        const thresholdTriggered = predictedSurplus >= threshold;
        const donationTriggered = manualSurplusMarked || thresholdTriggered;

        return {
            preparedServings,
            expectedAttendees,
            actualConsumption,
            expectedConsumption,
            predictedSurplus,
            thresholdTriggered,
            donationTriggered,
        };
    }

    statusColorForResult(status, hoursRemaining) {
        if (status === 'UNSAFE' || hoursRemaining <= 0) return 'red';
        if (status === 'REVIEW' || hoursRemaining <= 2) return 'yellow';
        return 'green';
    }

    async saveImage(imageBase64) {
        if (!imageBase64) return null;
        const matches = String(imageBase64).match(/^data:(image\/[a-zA-Z0-9.+-]+);base64,(.+)$/);
        if (!matches) return null;

        const extension = matches[1].split('/')[1]?.replace('jpeg', 'jpg') || 'jpg';
        const fileName = `food_${Date.now()}.${extension}`;
        const uploadDir = path.join(__dirname, '..', 'public', 'uploads');
        fs.mkdirSync(uploadDir, { recursive: true });
        fs.writeFileSync(path.join(uploadDir, fileName), Buffer.from(matches[2], 'base64'));
        return `/uploads/${fileName}`;
    }

    evaluateSafety({
        category,
        cooked_time,
        storage_type,
        food_type,
        packaging_type,
        reheated,
        reheated_count,
        smell_condition,
        quality_score,
        ai_flags,
    }) {
        const currentTime = new Date();
        const cookedTime = new Date(cooked_time);
        const foodAgeHours = Math.max(0, (currentTime.getTime() - cookedTime.getTime()) / (1000 * 60 * 60));
        const flags = Array.isArray(ai_flags) ? ai_flags : [];
        const reasons = [];
        let score = 100;
        let highRisk = false;
        let mediumRisk = false;

        const addReason = (reason) => {
            if (!reasons.includes(reason)) reasons.push(reason);
        };

        if (flags.includes('mold_detected')) {
            score -= 50;
            highRisk = true;
            addReason('Mold detected in the uploaded image');
        }
        if (flags.includes('discoloration')) {
            score -= 20;
            addReason('Visible discoloration detected');
        }
        if (flags.includes('burnt')) {
            score -= 10;
            addReason('Burnt areas detected');
        }
        if (flags.includes('contaminated')) {
            score -= 20;
            addReason('Visible contamination detected');
        }

        if (smell_condition === 'Bad') {
            score -= 40;
            highRisk = true;
            addReason('Bad smell reported');
        } else if (smell_condition === 'Slightly off') {
            score -= 15;
            mediumRisk = true;
            addReason('Slight smell issue reported');
        }

        if (packaging_type === 'Open') {
            score -= 10;
            mediumRisk = true;
            addReason('Open packaging increases contamination risk');
        } else if (packaging_type === 'Sealed') {
            addReason('Sealed packaging reduces contamination risk');
        }

        if (reheated && Number(reheated_count || 0) > 1) {
            score -= 15;
            mediumRisk = true;
            addReason('Food has been reheated multiple times');
        }

        if (storage_type === 'Room Temp' && foodAgeHours > 4) {
            score -= 40;
            highRisk = true;
            addReason('Food stayed at room temperature for more than 4 hours');
        }

        if (String(food_type || '').toLowerCase() === 'non-veg' && storage_type !== 'Refrigerated' && foodAgeHours > 2) {
            highRisk = true;
            addReason('Non-veg food exceeded the 2-hour unrefrigerated limit');
        }

        if (foodAgeHours >= 3 && foodAgeHours <= 6) {
            mediumRisk = true;
            addReason('Food age is in the medium-risk window');
        }

        if (storage_type === 'Refrigerated') {
            addReason('Food was stored under refrigeration');
        }

        if (foodAgeHours < 4 && flags.length === 0 && smell_condition === 'Normal') {
            addReason('Fresh food profile with no major AI issues');
        }

        const boundedScore = Math.max(0, Math.min(100, score));
        const blendedScore = Math.round((boundedScore + Number(quality_score || 100)) / 2);

        let status = 'SAFE';
        if (highRisk || blendedScore < 50) {
            status = 'UNSAFE';
        } else if (mediumRisk || blendedScore < 80) {
            status = 'REVIEW';
        }

        return {
            score: blendedScore,
            status,
            reasons,
            foodAgeHours,
        };
    }

    async addFood(foodData) {
        const prediction = this.calculateSurplusPrediction(foodData);
        if (!prediction.donationTriggered && !foodData.item_name) {
            throw new Error('Donation requires either manual surplus marking or detectable surplus data');
        }

        const expiry_time = this.calculateExpiry(
            foodData.category || foodData.item_name,
            foodData.cooked_time,
            foodData.storage_type
        );
        const image_url = await this.saveImage(foodData.image_base64);
        const safety = this.evaluateSafety(foodData);
        const hoursRemaining = Math.max(0, (expiry_time.getTime() - Date.now()) / (1000 * 60 * 60));
        const client_request_id = foodData.client_request_id || `REQ_${crypto.randomBytes(6).toString('hex')}`;

        const result = await foodRepository.create({
            ...foodData,
            image_url,
            expiry_time,
            predicted_surplus: prediction.predictedSurplus,
            threshold_triggered: prediction.thresholdTriggered,
            remaining_quantity: foodData.remaining_quantity || foodData.quantity,
            status_color: this.statusColorForResult(safety.status, hoursRemaining),
            client_request_id,
        });

        const donationId = typeof result === 'object' ? result.donationId : result;
        await foodRepository.saveSafetyCheck(donationId, {
            food_type: foodData.food_type,
            packaging_type: foodData.packaging_type,
            reheated: foodData.reheated,
            reheated_count: foodData.reheated_count,
            smell_condition: foodData.smell_condition,
            quality_score: foodData.quality_score,
            safety_status: safety.status,
            reasons: safety.reasons,
            ai_flags: foodData.ai_flags || [],
        });

        return {
            donationId,
            prediction,
            safetyStatus: safety.status,
            duplicate: typeof result === 'object' ? result.duplicate : false,
            client_request_id,
        };
    }

    async getDonorStats(donor_id) {
        const stats = await foodRepository.getStats(donor_id);
        return {
            ...stats,
            donationsCount: stats.activeDonations.length,
        };
    }

    async getAvailableFood() {
        return await foodRepository.getAvailable();
    }

    async getAnalytics(donorId) {
        return await foodRepository.getAnalytics(donorId);
    }

    async updateInventory(donationId, donorId, remainingQuantity) {
        return await foodRepository.updateInventory(donationId, donorId, remainingQuantity);
    }

    async getReceipt(donationId) {
        return await foodRepository.getReceipt(donationId);
    }

    async getVerification(donationId) {
        return await foodRepository.getVerification(donationId);
    }

    async verifyDelivery(donationId, otp) {
        return await foodRepository.verifyDelivery(donationId, otp);
    }

    async verifyQrToken(qrToken) {
        return await foodRepository.verifyQrToken(qrToken);
    }

    async getSafetyStatus(id) {
        const donation = await foodRepository.getById(id);
        if (!donation) throw new Error('Donation not found');
        const safetyCheck = await foodRepository.getSafetyCheck(id);

        const evaluation = this.evaluateSafety({
            category: donation.category,
            cooked_time: donation.cooked_time,
            storage_type: donation.storage_type,
            food_type: safetyCheck?.food_type || 'Veg',
            packaging_type: safetyCheck?.packaging_type || 'Closed Container',
            reheated: Boolean(safetyCheck?.reheated),
            reheated_count: Number(safetyCheck?.reheated_count || 0),
            smell_condition: safetyCheck?.smell_condition || 'Normal',
            quality_score: Number(safetyCheck?.quality_score || 100),
            ai_flags: safetyCheck?.ai_flags || [],
        });

        const freshnessIndex = calculateFreshnessIndex(donation.category, donation.cooked_time, donation.storage_type);
        const legacyStatus = getSafetyStatus(freshnessIndex);
        const hoursRemaining = Math.max(0, Math.round((new Date(donation.expiry_time).getTime() - Date.now()) / (1000 * 60 * 60 * 100)) / 10);
        const decision =
            evaluation.status === 'SAFE'
                ? 'SAFE TO DISTRIBUTE'
                : evaluation.status === 'REVIEW'
                    ? 'NEEDS REVIEW'
                    : 'UNSAFE';
        const statusColor = this.statusColorForResult(evaluation.status, hoursRemaining);

        return {
            donationId: id,
            itemName: donation.item_name,
            category: donation.category,
            quantity: donation.quantity,
            cookedTime: donation.cooked_time,
            expiryTime: donation.expiry_time,
            imageUrl: donation.image_url || null,
            storageType: donation.storage_type,
            foodType: safetyCheck?.food_type || 'Veg',
            packagingType: safetyCheck?.packaging_type || 'Closed Container',
            reheated: Boolean(safetyCheck?.reheated),
            reheatedCount: Number(safetyCheck?.reheated_count || 0),
            smellCondition: safetyCheck?.smell_condition || 'Normal',
            qualityScore: Number(safetyCheck?.quality_score || 100),
            aiFlags: safetyCheck?.ai_flags || [],
            freshnessIndex,
            safetyStatus: evaluation.status,
            smartDecision: decision,
            reasons: evaluation.reasons,
            foodAgeHours: Math.round(evaluation.foodAgeHours * 10) / 10,
            hoursRemaining,
            countdownSeconds: Math.max(0, Math.floor((new Date(donation.expiry_time).getTime() - Date.now()) / 1000)),
            metrics: {
                temp: legacyStatus === 'Risk' ? 29 : 23,
                humidity: legacyStatus === 'Risk' ? 62 : 48
            },
            eventName: donation.event_name || null,
            eventDate: donation.event_date || null,
            eventTime: donation.event_time || null,
            eventLocation: donation.event_location || donation.pickup_location,
            predictedSurplus: Number(donation.predicted_surplus || 0),
            remainingQuantity: donation.remaining_quantity || donation.quantity,
            statusColor,
            verification: donation.verification,
        };
    }
}

module.exports = new FoodService();
