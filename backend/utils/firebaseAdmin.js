const fs = require('fs');

let initialized = false;
let admin = null;

function getAdmin() {
    if (admin) return admin;
    try {
        // eslint-disable-next-line global-require
        admin = require('firebase-admin');
        return admin;
    } catch (_) {
        return null;
    }
}

function initFirebase() {
    if (initialized) return true;
    const adminLib = getAdmin();
    if (!adminLib) return false;

    const serviceAccountPath = process.env.FIREBASE_SERVICE_ACCOUNT_PATH;
    const serviceAccountJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;

    try {
        if (serviceAccountPath && fs.existsSync(serviceAccountPath)) {
            // eslint-disable-next-line import/no-dynamic-require, global-require
            const serviceAccount = require(serviceAccountPath);
            adminLib.initializeApp({
                credential: adminLib.credential.cert(serviceAccount),
            });
            initialized = true;
            return true;
        }

        if (serviceAccountJson) {
            const serviceAccount = JSON.parse(serviceAccountJson);
            adminLib.initializeApp({
                credential: adminLib.credential.cert(serviceAccount),
            });
            initialized = true;
            return true;
        }
    } catch (error) {
        console.error('Failed to initialize Firebase Admin:', error.message);
    }

    return false;
}

async function sendPush({ token, title, body, data = {} }) {
    if (!initFirebase()) return { sent: false, reason: 'firebase_not_configured' };

    await getAdmin().messaging().send({
        token,
        notification: { title, body },
        data: Object.fromEntries(Object.entries(data).map(([k, v]) => [k, String(v)])),
    });
    return { sent: true };
}

module.exports = {
    initFirebase,
    sendPush,
};
