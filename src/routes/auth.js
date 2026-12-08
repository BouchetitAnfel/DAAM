const express = require('express');
const db = require('../config/db');
const env = require('../config/env');
const v = require('../utils/validate');
const password = require('../utils/password');
const audit = require('../utils/audit');
const { HttpError, asyncHandler } = require('../utils/httpError');
const { createSession, verifyToken } = require('../middleware/auth');
const { loginLimiter, registerLimiter } = require('../middleware/rateLimit');

const router = express.Router();

// POST /api/auth/register
// Public registration ALWAYS creates a "client".
// Any "role" sent by the app is ignored: otherwise anyone could make themselves
// a pharmacist and edit the whole store. Pharmacists are created by an admin:
//   npm run create-pharmacist -- --name "..." --email "..."
router.post('/register', registerLimiter, asyncHandler(async (req, res) => {
    const body = req.body || {};
    const name = v.str(body.name, 'Name', { min: 2, max: 100 });
    const email = v.email(body.email);
    const plain = v.newPassword(body.password);

    const [existing] = await db.execute('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.length > 0) {
        throw new HttpError(409, 'Email already registered.');
    }

    const [result] = await db.execute(
        "INSERT INTO users (name, email, password_hash, role) VALUES (?, ?, ?, 'client')",
        [name, email, await password.hash(plain)]
    );
    const user = { id: result.insertId, name, role: 'client' };
    await audit(req, 'user.register', { userId: user.id, entity: 'user', entityId: user.id });

    const { token, expiresAt } = await createSession(user, req);
    res.status(201).json({ ...user, token, expires_at: expiresAt });
}));

// POST /api/auth/login
router.post('/login', loginLimiter, asyncHandler(async (req, res) => {
    const body = req.body || {};
    if (typeof body.email !== 'string' || typeof body.password !== 'string' || !body.email || !body.password) {
        throw new HttpError(400, 'Email and password are required.');
    }
    const email = body.email.trim().toLowerCase();

    const [rows] = await db.execute(
        `SELECT id, name, role, password_hash, failed_login_count,
                locked_until IS NOT NULL AND locked_until > NOW() AS locked
         FROM users WHERE email = ?`,
        [email]
    );
    const u = rows[0];

    if (u && u.locked) {
        await audit(req, 'auth.login_blocked', { userId: u.id });
        throw new HttpError(429, `Account temporarily locked after too many failed attempts. Try again in ${env.auth.lockMinutes} minutes.`);
    }

    // always run bcrypt (dummy hash if the user does not exist) -> same response time
    const ok = await password.verify(body.password, u ? u.password_hash : password.DUMMY_HASH);

    if (!u || !ok) {
        if (u) {
            const fails = u.failed_login_count + 1;
            const lock = fails >= env.auth.maxFailedLogins;
            await db.execute(
                `UPDATE users SET failed_login_count = ?,
                    locked_until = IF(?, NOW() + INTERVAL ? MINUTE, locked_until)
                 WHERE id = ?`,
                [lock ? 0 : fails, lock ? 1 : 0, String(env.auth.lockMinutes), u.id]
            );
            await audit(req, lock ? 'auth.account_locked' : 'auth.login_failed', { userId: u.id });
        }
        // same message whether the email exists or not (no account enumeration)
        throw new HttpError(401, 'Invalid email or password.');
    }

    // success: reset counters, silently upgrade old password hashes
    if (password.needsRehash(u.password_hash)) {
        await db.execute(
            'UPDATE users SET password_hash = ?, failed_login_count = 0, locked_until = NULL WHERE id = ?',
            [await password.hash(body.password), u.id]
        );
    } else if (u.failed_login_count > 0) {
        await db.execute('UPDATE users SET failed_login_count = 0, locked_until = NULL WHERE id = ?', [u.id]);
    }

    const user = { id: u.id, name: u.name, role: u.role };
    const { token, expiresAt } = await createSession(user, req);
    await audit(req, 'auth.login', { userId: u.id });
    res.json({ ...user, token, expires_at: expiresAt });
}));

// GET /api/auth/me -> is my token still valid? (auto-login when the app starts)
router.get('/me', verifyToken, (req, res) => {
    res.json({ id: req.user.id, name: req.user.name, role: req.user.role });
});

// POST /api/auth/logout -> revoke THIS session: the token is dead immediately
router.post('/logout', verifyToken, asyncHandler(async (req, res) => {
    await db.execute('UPDATE sessions SET revoked = 1 WHERE id = ?', [req.user.sessionHash]);
    await audit(req, 'auth.logout');
    res.json({ message: 'Logged out successfully.' });
}));

// POST /api/auth/logout-all -> revoke every session of this user (lost/stolen phone)
router.post('/logout-all', verifyToken, asyncHandler(async (req, res) => {
    await db.execute('UPDATE sessions SET revoked = 1 WHERE user_id = ?', [req.user.id]);
    await audit(req, 'auth.logout_all');
    res.json({ message: 'Logged out from all devices.' });
}));

// GET /api/auth/sessions -> my active devices
router.get('/sessions', verifyToken, asyncHandler(async (req, res) => {
    const [rows] = await db.execute(
        `SELECT id, user_agent, ip_address, created_at, last_used_at, expires_at
         FROM sessions
         WHERE user_id = ? AND revoked = 0 AND expires_at > NOW()
           AND last_used_at > (NOW() - INTERVAL ? MINUTE)
         ORDER BY last_used_at DESC`,
        [req.user.id, String(env.auth.idleMinutes)]
    );
    res.json(rows.map((s) => ({
        id: s.id.slice(0, 12),          // short public id, never the full hash
        current: s.id === req.user.sessionHash,
        user_agent: s.user_agent,
        ip_address: s.ip_address,
        created_at: s.created_at,
        last_used_at: s.last_used_at,
        expires_at: s.expires_at,
    })));
}));

// DELETE /api/auth/sessions/:id -> log out one specific device
router.delete('/sessions/:id', verifyToken, asyncHandler(async (req, res) => {
    const shortId = String(req.params.id);
    if (!/^[0-9a-f]{12}$/.test(shortId)) throw new HttpError(400, 'Invalid session id.');
    const [result] = await db.execute(
        'UPDATE sessions SET revoked = 1 WHERE user_id = ? AND LEFT(id, 12) = ? AND revoked = 0',
        [req.user.id, shortId]
    );
    if (result.affectedRows === 0) throw new HttpError(404, 'Session not found.');
    await audit(req, 'auth.session_revoked');
    res.json({ message: 'Device logged out.' });
}));

module.exports = router;
