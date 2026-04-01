const test = require('node:test');
const assert = require('node:assert/strict');

const {
    calculateFreshnessIndex,
    getSafetyStatus,
} = require('../utils/safetyAlgorithm');

test('calculateFreshnessIndex returns a bounded value', () => {
    const index = calculateFreshnessIndex('rice', new Date().toISOString(), 'Room Temp');
    assert.ok(index >= 0 && index <= 100);
});

test('getSafetyStatus maps thresholds', () => {
    assert.equal(getSafetyStatus(80), 'Safe');
    assert.equal(getSafetyStatus(50), 'Warning');
    assert.equal(getSafetyStatus(20), 'Risk');
});
