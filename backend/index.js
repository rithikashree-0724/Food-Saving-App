const express = require('express');
const cors = require('cors');
const http = require('http');
const path = require('path');
const socketManager = require('./utils/socketManager');
require('dotenv').config();

const db = require('./config/db');
const authRoutes = require('./routes/authRoutes');
const foodRoutes = require('./routes/foodRoutes');
const ngoRoutes = require('./routes/ngoRoutes');
const volunteerRoutes = require('./routes/volunteerRoutes');
const notificationRoutes = require('./routes/notificationRoutes');
const adminRoutes = require('./routes/adminRoutes');

const app = express();
const server = http.createServer(app);
const PORT = process.env.PORT || 3000;

// Initialize Socket.io
socketManager.init(server);

app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use('/uploads', express.static(path.join(__dirname, 'public', 'uploads')));

// Routes
app.use('/api/auth', authRoutes);
// ... existing app.use remains same or expanded
app.use('/api/food', foodRoutes);
app.use('/api/ngo', ngoRoutes);
app.use('/api/volunteer', volunteerRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/admin', adminRoutes);

// Basic health check route
app.get('/', (req, res) => {
    res.send('Smart Food Saver Backend is running with Real-time Support!');
});

// Test DB connection
app.get('/test-db', async (req, res) => {
    try {
        const [rows] = await db.query('SELECT 1 + 1 AS solution');
        res.json({ message: 'Database connection successful!', solution: rows[0].solution });
    } catch (error) {
        res.status(500).json({ message: 'Database connection failed!', details: error.message });
    }
});

async function startServer() {
    try {
        await db.init();
        server.listen(PORT, () => {
            console.log(`Server is running on port ${PORT}`);
        });
    } catch (error) {
        console.error('Failed to initialize database:', error.message);
        process.exit(1);
    }
}

startServer();
