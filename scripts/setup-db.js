// npm run setup-db
// Run by the ADMIN (not by the API):
//   1. applies the SQL files of database/migrations that were not applied yet
//   2. creates/updates the API's own MySQL account (DB_USER / DB_PASSWORD from .env)
//      with the MINIMUM rights it needs (principle of least privilege)
const fs = require('fs');
const path = require('path');
const adminConnection = require('./admin-connection');

const DB_NAME = process.env.DB_NAME || 'pharma_db';
const APP_USER = process.env.DB_USER;
const APP_PASSWORD = process.env.DB_PASSWORD;
const APP_HOSTS = ['localhost', '127.0.0.1', '::1']; // the API runs on the same machine only


const GRANTS = {
    users: 'SELECT, INSERT, UPDATE (name, password_hash, address, latitude, longitude, profile_picture, failed_login_count, locked_until)',
    products: 'SELECT, INSERT, UPDATE, DELETE',
    orders: 'SELECT, INSERT',               // orders are legal/financial records: no UPDATE/DELETE
    order_items: 'SELECT, INSERT',
    sessions: 'SELECT, INSERT, UPDATE, DELETE',
    audit_logs: 'SELECT, INSERT',           // append-only: logs cannot be altered or erased
};

async function main() {
    if (!APP_USER || !APP_PASSWORD) throw new Error('DB_USER and DB_PASSWORD must be set in .env');
    if (APP_USER === 'root') throw new Error('DB_USER must not be root: use a dedicated account');

    // multipleStatements only here: this admin script runs whole .sql files
    const conn = await adminConnection({ multipleStatements: true });

    await conn.query(`CREATE TABLE IF NOT EXISTS schema_migrations (
        name varchar(255) NOT NULL PRIMARY KEY,
        applied_at timestamp NOT NULL DEFAULT current_timestamp()
    )`);

    const dir = path.join(__dirname, '..', 'database', 'migrations');
    const files = fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort();
    const [done] = await conn.query('SELECT name FROM schema_migrations');
    const applied = new Set(done.map((r) => r.name));

    for (const file of files) {
        if (applied.has(file)) continue;
        process.stdout.write(`Applying ${file}... `);
        await conn.query(fs.readFileSync(path.join(dir, file), 'utf8'));
        await conn.query('INSERT INTO schema_migrations (name) VALUES (?)', [file]);
        console.log('done');
    }

    for (const host of APP_HOSTS) {
        await conn.query('CREATE USER IF NOT EXISTS ?@? IDENTIFIED BY ?', [APP_USER, host, APP_PASSWORD]);
        await conn.query('ALTER USER ?@? IDENTIFIED BY ?', [APP_USER, host, APP_PASSWORD]);
        await conn.query('REVOKE ALL PRIVILEGES, GRANT OPTION FROM ?@?', [APP_USER, host]);
        for (const [table, rights] of Object.entries(GRANTS)) {
            await conn.query(`GRANT ${rights} ON \`${DB_NAME}\`.\`${table}\` TO ?@?`, [APP_USER, host]);
        }
    }
    await conn.query('FLUSH PRIVILEGES');
    await conn.end();

    console.log(`Database ready. API account "${APP_USER}" has least-privilege access to ${DB_NAME}.`);
}

main().catch((err) => {
    console.error('setup-db failed:', err.code || '', err.message);
    process.exit(1);
});
