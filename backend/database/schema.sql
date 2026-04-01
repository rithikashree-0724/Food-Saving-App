CREATE DATABASE IF NOT EXISTS smart_food_saver;
USE smart_food_saver;

-- Users table
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE,
    phone VARCHAR(20) UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('Donor', 'Volunteer', 'NGO', 'Admin') NOT NULL,
    profile_image VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Food Donations table
CREATE TABLE IF NOT EXISTS food_donations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    donor_id INT,
    item_name VARCHAR(255) NOT NULL,
    category VARCHAR(100),
    quantity VARCHAR(100),
    cooked_time DATETIME,
    expiry_time DATETIME,
    storage_type ENUM('Room Temp', 'Refrigerated', 'Frozen') DEFAULT 'Room Temp',
    pickup_location VARCHAR(255),
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    image_url VARCHAR(255),
    status ENUM('Pending', 'Waiting for Pickup', 'Volunteer Assigned', 'In Transit', 'Delivered', 'Expired') DEFAULT 'Pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (donor_id) REFERENCES users(id)
);

-- NGOs table
CREATE TABLE IF NOT EXISTS ngos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    org_name VARCHAR(255) NOT NULL,
    address VARCHAR(255),
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    capacity VARCHAR(100),
    urgency_level ENUM('Normal', 'High', 'Urgent') DEFAULT 'Normal',
    verified TINYINT(1) DEFAULT 0,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Volunteers table
CREATE TABLE IF NOT EXISTS volunteers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    availability TINYINT(1) DEFAULT 1,
    current_latitude DECIMAL(10, 8),
    current_longitude DECIMAL(11, 8),
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Tasks table (Assignment of volunteer to donation)
CREATE TABLE IF NOT EXISTS tasks (
    id INT AUTO_INCREMENT PRIMARY KEY,
    food_id INT,
    volunteer_id INT,
    ngo_id INT,
    status ENUM('Assigned', 'Accepted', 'Picked Up', 'In Transit', 'Delivered', 'Cancelled') DEFAULT 'Assigned',
    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at DATETIME,
    FOREIGN KEY (food_id) REFERENCES food_donations(id),
    FOREIGN KEY (volunteer_id) REFERENCES users(id),
    FOREIGN KEY (ngo_id) REFERENCES ngos(id)
);

-- Tracking table (Real-time updates)
CREATE TABLE IF NOT EXISTS tracking (
    id INT AUTO_INCREMENT PRIMARY KEY,
    task_id INT,
    status_message VARCHAR(255),
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (task_id) REFERENCES tasks(id)
);

-- Notifications table
CREATE TABLE IF NOT EXISTS notifications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    message TEXT,
    type VARCHAR(50),
    is_read TINYINT(1) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Notification preferences
CREATE TABLE IF NOT EXISTS notification_preferences (
    user_id INT PRIMARY KEY,
    push_enabled TINYINT(1) DEFAULT 1,
    email_enabled TINYINT(1) DEFAULT 0,
    sms_enabled TINYINT(1) DEFAULT 0,
    expiry_alerts TINYINT(1) DEFAULT 1,
    pickup_reminders TINYINT(1) DEFAULT 1,
    assignment_alerts TINYINT(1) DEFAULT 1,
    availability_alerts TINYINT(1) DEFAULT 1,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Push device token storage (FCM)
CREATE TABLE IF NOT EXISTS user_device_tokens (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    token VARCHAR(512) NOT NULL UNIQUE,
    platform VARCHAR(32) DEFAULT 'android',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Per-volunteer task rejection tracking
CREATE TABLE IF NOT EXISTS volunteer_task_rejections (
    id INT AUTO_INCREMENT PRIMARY KEY,
    volunteer_id INT NOT NULL,
    task_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY unique_volunteer_task_rejection (volunteer_id, task_id),
    FOREIGN KEY (volunteer_id) REFERENCES users(id),
    FOREIGN KEY (task_id) REFERENCES tasks(id)
);
