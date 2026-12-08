const fs = require('fs');
const http = require('http');
const https = require('https');
const env = require('./config/env');
const db = require('./config/db');
const app = require('./app');

function createServer() {
    if (!env.https.enabled) {
        console.warn('WARNING: HTTPS is disabled. Passwords and tokens travel in clear text. Development only!');
        return http.createServer(app);
    }
    return https.createServer({
        key: fs.readFileSync(env.https.keyPath),
        cert: fs.readFileSync(env.https.certPath),
        minVersion: 'TLSv1.2', // TLS 1.0/1.1 are broken and refused
    }, app);
}

async function checkDatabase() {
    try {
        await db.execute('SELECT 1 FROM sessions LIMIT 1');
        await db.execute('SELECT 1 FROM audit_logs LIMIT 1');
        await db.execute('SELECT failed_login_count, locked_until FROM users LIMIT 1');
    } catch (err) {
        if (err.code === 'ECONNREFUSED') throw new Error('Cannot reach MySQL. Is XAMPP MySQL started?');
        if (err.code === 'ER_ACCESS_DENIED_ERROR') throw new Error('MySQL refused DB_USER/DB_PASSWORD. Run: npm run setup-db');
        if (err.code === 'ER_NO_SUCH_TABLE' || err.code === 'ER_BAD_FIELD_ERROR') {
            throw new Error('Database schema is not up to date. Run: npm run setup-db');
        }
        throw err;
    }
}

// remove expired / revoked sessions every hour
function startSessionCleanup() {
    const timer = setInterval(() => {
        db.execute('DELETE FROM sessions WHERE expires_at < NOW() OR revoked = 1')
            .catch((err) => console.error('[cleanup]', err.code || err.message));
    }, 60 * 60 * 1000);
    timer.unref();
}

async function main() {
    await checkDatabase();
    const server = createServer();

    // slow-client protection (slowloris-style attacks)
    server.headersTimeout = 20000;
    server.requestTimeout = 30000;

    server.listen(env.port, () => {
        console.log(`Pharma API running on ${env.https.enabled ? 'https' : 'http'}://localhost:${env.port} (${env.nodeEnv})`);
    });
    server.on('error', (err) => {
        console.error(err.code === 'EADDRINUSE' ? `Port ${env.port} is already in use.` : err);
        process.exit(1);
    });
    startSessionCleanup();

    // graceful shutdown: finish current requests, close DB connections
    const shutdown = () => {
        console.log('Shutting down...');
        server.close(() => db.end().finally(() => process.exit(0)));
        setTimeout(() => process.exit(1), 10000).unref();
    };
    process.on('SIGINT', shutdown);
    process.on('SIGTERM', shutdown);
}

main().catch((err) => {
    console.error('Startup failed:', err.message);
    process.exit(1);
});
