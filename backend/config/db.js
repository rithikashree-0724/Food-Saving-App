const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');
require('dotenv').config();

const dbName = (process.env.DB_NAME || 'smart_food_saver').replace(/[^a-zA-Z0-9_]/g, '');

let pool;
let initialized = false;

function getPool() {
    if (!pool) {
        pool = mysql.createPool({
            host: process.env.DB_HOST,
            user: process.env.DB_USER,
            password: process.env.DB_PASS,
            database: dbName,
            waitForConnections: true,
            connectionLimit: 10,
            queueLimit: 0,
            multipleStatements: true,
        });
    }
    return pool;
}

async function ensureDatabaseExists() {
    const bootstrap = await mysql.createConnection({
        host: process.env.DB_HOST,
        user: process.env.DB_USER,
        password: process.env.DB_PASS,
    });
    try {
        await bootstrap.query(`CREATE DATABASE IF NOT EXISTS \`${dbName}\``);
    } finally {
        await bootstrap.end();
    }
}

async function runSchema() {
    const schemaPath = path.join(__dirname, '..', 'database', 'schema.sql');
    if (!fs.existsSync(schemaPath)) return;
    const schemaSql = fs.readFileSync(schemaPath, 'utf8');
    await getPool().query(schemaSql);
}

async function init() {
    if (initialized) return;
    try {
        await getPool().query('SELECT 1');
    } catch (error) {
        if (error?.code !== 'ER_BAD_DB_ERROR') {
            throw error;
        }
        await ensureDatabaseExists();
        if (pool) {
            await pool.end();
            pool = null;
        }
        await getPool().query('SELECT 1');
    }

    await runSchema();
    initialized = true;
}

async function query(...args) {
    await init();
    return getPool().query(...args);
}

async function execute(...args) {
    await init();
    return getPool().execute(...args);
}

async function getConnection() {
    await init();
    return getPool().getConnection();
}

module.exports = {
    init,
    query,
    execute,
    getConnection,
};
