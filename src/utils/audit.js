const db = require('../config/db');

// Audit trail: WHO did WHAT, WHEN, from WHERE.
// The API's database account can only INSERT/SELECT this table (no UPDATE/DELETE),
// so even if the API is hacked, the attacker cannot erase their tracks.
async function audit(req, action, { userId, entity = null, entityId = null, details = null } = {}) {
    try {
        await db.execute(
            'INSERT INTO audit_logs (user_id, action, entity, entity_id, details, ip_address) VALUES (?, ?, ?, ?, ?, ?)',
            [
                userId !== undefined ? userId : (req.user ? req.user.id : null),
                action,
                entity,
                entityId,
                details ? JSON.stringify(details).slice(0, 2000) : null,
                req.ip || null,
            ]
        );
    } catch (err) {
        // auditing must never break the real request, but we want to know it failed
        console.error(`[audit] failed to record ${action}:`, err.code || err.message);
    }
}

module.exports = audit;
