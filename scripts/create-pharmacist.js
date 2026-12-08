// Creates a pharmacist account, or promotes an existing user. ADMIN ONLY (run on the server).
//   npm run create-pharmacist -- --name "Dr Amina" --email amina@pharma.dz
//   npm run create-pharmacist -- --promote someone@mail.com
// A strong random password is generated and shown ONCE: give it to the pharmacist,
// who changes it from the app (profile -> password).
// Uses the MySQL admin account: the API's own account is not allowed to change roles.
const crypto = require('crypto');
const adminConnection = require('./admin-connection');
const password = require('../src/utils/password');
const v = require('../src/utils/validate');

function arg(name) {
    const i = process.argv.indexOf(`--${name}`);
    return i > -1 ? process.argv[i + 1] : undefined;
}

async function main(conn) {
    const promote = arg('promote');
    if (promote) {
        const email = v.email(promote);
        const [users] = await conn.execute('SELECT id FROM users WHERE email = ?', [email]);
        if (users.length === 0) throw new Error(`No user with email ${email}`);
        await conn.execute("UPDATE users SET role = 'pharmacist' WHERE id = ?", [users[0].id]);
        await conn.execute('UPDATE sessions SET revoked = 1 WHERE user_id = ?', [users[0].id]);
        await conn.execute("INSERT INTO audit_logs (action, entity, entity_id) VALUES ('admin.promote_pharmacist', 'user', ?)", [users[0].id]);
        console.log(`${email} is now a pharmacist (must log in again).`);
        return;
    }

    const name = v.str(arg('name'), 'Name (--name)', { min: 2, max: 100 });
    const email = v.email(arg('email'));
    const plain = crypto.randomBytes(12).toString('base64url') + '7a'; // ~96 random bits
    const [r] = await conn.execute(
        "INSERT INTO users (name, email, password_hash, role) VALUES (?, ?, ?, 'pharmacist')",
        [name, email, await password.hash(plain)]
    );
    await conn.execute("INSERT INTO audit_logs (action, entity, entity_id) VALUES ('admin.create_pharmacist', 'user', ?)", [r.insertId]);
    console.log(`Pharmacist created: ${email}`);
    console.log(`Temporary password (shown once): ${plain}`);
}

(async () => {
    const conn = await adminConnection();
    try {
        await main(conn);
    } catch (err) {
        console.error('Error:', err.code === 'ER_DUP_ENTRY' ? 'email already exists (use --promote)' : err.message);
        process.exitCode = 1;
    } finally {
        await conn.end();
    }
})();
