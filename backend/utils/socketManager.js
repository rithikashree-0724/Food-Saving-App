const { Server } = require('socket.io');

class SocketManager {
    constructor() {
        this.io = null;
    }

    init(server) {
        this.io = new Server(server, {
            cors: {
                origin: '*',
                methods: ['GET', 'POST']
            }
        });

        this.io.on('connection', (socket) => {
            console.log('User connected:', socket.id);

            socket.on('join_donation', (donationId) => {
                socket.join(`donation_${donationId}`);
                console.log(`Socket ${socket.id} joined donation_${donationId}`);
            });

            socket.on('join_user', (userId) => {
                socket.join(`user_${userId}`);
                console.log(`Socket ${socket.id} joined user_${userId}`);
            });

            socket.on('disconnect', () => {
                console.log('User disconnected:', socket.id);
            });
        });

        return this.io;
    }

    emitStatusUpdate(donationId, status, data = {}) {
        if (this.io) {
            this.io.to(`donation_${donationId}`).emit('status_update', {
                donationId,
                status,
                ...data,
                timestamp: new Date()
            });
        }
    }

    emitLocationUpdate(donationId, location) {
        if (this.io) {
            this.io.to(`donation_${donationId}`).emit('location_update', {
                donationId,
                location,
                timestamp: new Date()
            });
        }
    }
}

module.exports = new SocketManager();
