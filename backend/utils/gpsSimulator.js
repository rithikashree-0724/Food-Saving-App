const socketManager = require('./socketManager');

/**
 * GPS Simulator
 * Simulates volunteer movement for real-time tracking demonstration.
 */
class GpsSimulator {
    constructor() {
        this.intervals = {};
    }

    startSimulation(donationId, startLat, startLng, endLat, endLng) {
        if (this.intervals[donationId]) return;

        let currentLat = parseFloat(startLat);
        let currentLng = parseFloat(startLng);
        const steps = 20;
        const latStep = (parseFloat(endLat) - currentLat) / steps;
        const lngStep = (parseFloat(endLng) - currentLng) / steps;
        let count = 0;

        console.log(`Starting GPS simulation for donation ${donationId}`);

        this.intervals[donationId] = setInterval(() => {
            currentLat += latStep;
            currentLng += lngStep;
            count++;

            socketManager.emitLocationUpdate(donationId, {
                latitude: currentLat,
                longitude: currentLng,
                eta: `${21 - count} mins`
            });

            if (count >= steps) {
                this.stopSimulation(donationId);
            }
        }, 5000); // Update every 5 seconds
    }

    stopSimulation(donationId) {
        if (this.intervals[donationId]) {
            clearInterval(this.intervals[donationId]);
            delete this.intervals[donationId];
            console.log(`Stopped GPS simulation for donation ${donationId}`);
        }
    }
}

module.exports = new GpsSimulator();
