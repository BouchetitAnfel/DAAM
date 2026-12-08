// Token management + server-side sessions.
//
// Login -> we create a random session id (256 bits) and a row in `sessions`.
//          The client receives a signed JWT that contains that id (jti).
//          The DB stores only the SHA-256 HASH of the id: a leaked database
//          does not give anyone usable tokens.
// Request -> the JWT signature, issuer, audience, algorithm and expiry are checked,
//            THEN the session row must exist, not be revoked, not be expired, and
//            have been used in the last SESSION_IDLE_MINUTES.
//            The user's role is read from the DATABASE, not trusted from the token,
//            so a role change or a deleted account takes effect immediately.
const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const db = require('../config/db');
const env = require('../config/env');
const { HttpError } = require('../utils/httpError');

const sha256 = (s) => crypto.createHash('sha256').update(s).digest('hex');

async function createSession(user, req) {
    const sessionId = crypto.randomBytes(32).toString('hex');
    const expiresAt = new Date(Date.now() + env.auth.absoluteHours * 3600 * 1000);

    await db.execute(
        'INSERT INTO sessions (id, user_id, user_agent, ip_address, expires_at) VALUES (?, ?, ?, ?, ?)',
        [sha256(sessionId), user.id, String(req.headers['user-agent'] || '').slice(0, 255), req.ip || null, expiresAt]
    );

    // keep at most N active sessions per user: revoke the oldest ones
    await db.execute(
        `UPDATE sessions SET revoked = 1
         WHERE user_id = ? AND revoked = 0 AND id NOT IN (
            SELECT id FROM (
                SELECT id FROM sessions WHERE user_id = ? AND revoked = 0
                ORDER BY created_at DESC LIMIT ${Number(env.auth.maxSessionsPerUser)}
            ) AS keep_rows
         )`,
        [user.id, user.id]
    );

    const token = jwt.sign(
        { name: user.name, role: user.role },
        env.auth.jwtSecret,
        {
            algorithm: 'HS256',
            subject: String(user.id),
            jwtid: sessionId,
            issuer: env.auth.jwtIssuer,
            audience: env.auth.jwtAudience,
            expiresIn: `${env.auth.absoluteHours}h`,
        }
    );
    return { token, expiresAt };
}

async function verifyToken(req, res, next) {
    try {
        const header = req.headers.authorization || '';
        const [scheme, token] = header.split(' ');
        if (scheme !== 'Bearer' || !token) {
            throw new HttpError(401, 'Authentication required.');
        }

        let payload;
        try {
            payload = jwt.verify(token, env.auth.jwtSecret, {
                algorithms: ['HS256'],          // refuse "alg: none" and algorithm-swap attacks
                issuer: env.auth.jwtIssuer,
                audience: env.auth.jwtAudience,
            });
        } catch {
            throw new HttpError(401, 'Invalid or expired session. Please log in again.');
        }

        const sessionHash = sha256(String(payload.jti || ''));
        const [rows] = await db.execute(
            `SELECT u.id, u.name, u.role, s.last_used_at < (NOW() - INTERVAL 1 MINUTE) AS stale
             FROM sessions s JOIN users u ON u.id = s.user_id
             WHERE s.id = ? AND s.user_id = ? AND s.revoked = 0
               AND s.expires_at > NOW()
               AND s.last_used_at > (NOW() - INTERVAL ? MINUTE)`,
            [sessionHash, Number(payload.sub), String(env.auth.idleMinutes)]
        );
        if (rows.length === 0) {
            throw new HttpError(401, 'Session expired or logged out. Please log in again.');
        }

        // sliding idle timeout (written at most once per minute to spare the DB)
        if (rows[0].stale) {
            await db.execute('UPDATE sessions SET last_used_at = NOW() WHERE id = ?', [sessionHash]);
        }

        req.user = { id: rows[0].id, name: rows[0].name, role: rows[0].role, sessionHash };
        next();
    } catch (err) {
        next(err);
    }
}

// Role-based access control
const requireRole = (...roles) => (req, res, next) => {
    if (!req.user || !roles.includes(req.user.role)) {
        return next(new HttpError(403, 'You are not allowed to do this.'));
    }
    next();
};

module.exports = { createSession, verifyToken, requireRole, sha256 };
