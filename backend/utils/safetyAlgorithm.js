/**
 * Smart Safety Algorithm for Food Freshness
 * Calculates Freshness Index based on:
 * - Food Type
 * - Cooked Time vs Current Time
 * - Storage Type
 * - Environmental factors (simulated)
 */

const calculateFreshnessIndex = (foodType, cookedTime, storageType, currentTemp = 25) => {
    const cooked = new Date(cookedTime);
    const now = new Date();
    const ageInHours = (now - cooked) / (1000 * 60 * 60);

    // Baseline shelf life in hours at 25°C (Room Temp)
    const baselineShelfLife = {
        'rice': 6,
        'biryani': 8,
        'curry': 5,
        'vegetables': 12,
        'bakery': 24,
        'sweets': 48,
        'dairy': 4
    };

    const baseline = baselineShelfLife[foodType.toLowerCase()] || 6;
    
    // Storage Multiplier
    let storageMultiplier = 1.0;
    if (storageType === 'Refrigerated') storageMultiplier = 3.0;
    if (storageType === 'Heated') storageMultiplier = 1.5;

    // Adjusted Shelf Life
    const adjustedShelfLife = baseline * storageMultiplier;

    // Freshness Index Calculation (0 to 100)
    let index = 100 * (1 - (ageInHours / adjustedShelfLife));
    
    // Safety Penalties (Simulated environmental impact)
    if (currentTemp > 30) index -= 5;
    if (currentTemp > 35) index -= 15;

    return Math.max(0, Math.min(100, Math.round(index)));
};

const getSafetyStatus = (index) => {
    if (index > 70) return 'Safe';
    if (index > 40) return 'Warning';
    return 'Risk';
};

/**
 * Smart Safety Decision Matrix (Main Innovation)
 * Combines index with quality classification.
 */
const getSmartDecision = (index, quality = 'Good') => {
    if (index > 70 && quality === 'Good') return '✅ SAFE';
    if (index > 40 || quality === 'Fair') return '⚠️ DELIVER FAST';
    return '❌ NOT SAFE';
};

module.exports = { calculateFreshnessIndex, getSafetyStatus, getSmartDecision };
