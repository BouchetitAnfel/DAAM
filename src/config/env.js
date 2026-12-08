// Loads and validates every setting from the .env file.
// Secrets live ONLY in .env (never in the code, never in git).
// The server refuses to start if a required secret is missing or too weak.
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '..', '.env'), quiet: true });

const ROOT = path.join(__dirname, '..', '..');

function required(name) {
    const v = process.env[name];
    if (v === undefined || v === '') {
        throw new Error(`Missing required setting ${name} in .env (see .env.example)`);
    }
    return v;
}
function secret(name) {
    const v = required(name);
    if (v.length < 32) throw new Error(`${name} must be at least 32 characters long`);
    return v;
}
function int(name, def) {
    const v = process.env[name];
    if (v === undefined || v === '') return def;
    const n = parseInt(v, 10);
    if (isNaN(n)) throw new Error(`${name} must be a number`);
    return n;
}
function bool(name, def) {
    const v = process.env[name];
    if (v === undefined || v === '') return def;
    return v === 'true' || v === '1';
}
function list(name) {
    return (process.env[name] || '').split(',').map(s => s.trim()).filter(Boolean);
}
function resolvePath(p) {
    return path.isAbsolute(p) ? p : path.join(ROOT, p);
}

const env = {
    nodeEnv: process.env.NODE_ENV || 'development',
    isProd: process.env.NODE_ENV === 'production',
    port: int('PORT', 3000),

    https: {
        enabled: bool('USE_HTTPS', true),
        keyPath: resolvePath(process.env.TLS_KEY_PATH || 'certs/key.pem'),
        certPath: resolvePath(process.env.TLS_CERT_PATH || 'certs/cert.pem'),
    },

    db: {
        host: process.env.DB_HOST || 'localhost',
        port: int('DB_PORT', 3306),
        user: required('DB_USER'),
        password: required('DB_PASSWORD'),
        name: process.env.DB_NAME || 'pharma_db',
    },

    auth: {
        jwtSecret: secret('JWT_SECRET'),
        jwtIssuer: 'pharma-api',
        jwtAudience: 'pharma-mobile',
        idleMinutes: int('SESSION_IDLE_MINUTES', 30),       // logged out after 30 min without activity
        absoluteHours: int('SESSION_ABSOLUTE_HOURS', 8),    // logged out after 8 h whatever happens
        maxSessionsPerUser: int('MAX_SESSIONS_PER_USER', 5),
        bcryptRounds: int('BCRYPT_ROUNDS', 12),
        maxFailedLogins: int('MAX_FAILED_LOGINS', 5),
        lockMinutes: int('LOCK_MINUTES', 15),
    },

    corsOrigins: list('CORS_ORIGINS'),     // empty = no browser website may call the API
    trustProxy: int('TRUST_PROXY', 0),     // number of reverse proxies in front (0 = none)
    uploadDir: resolvePath(process.env.UPLOAD_DIR || 'uploads'),
};

if (env.isProd && !env.https.enabled) {
    throw new Error('USE_HTTPS must be true in production');
}

module.exports = env;
