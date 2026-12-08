const express = require('express');
const db = require('../config/db');
const v = require('../utils/validate');
const password = require('../utils/password');
const audit = require('../utils/audit');
const { HttpError, asyncHandler } = require('../utils/httpError');
const { verifyToken } = require('../middleware/auth');
const { avatarUpload, deleteUpload } = require('../middleware/upload');

const router = express.Router();

// Only these columns ever leave the server. password_hash, failed_login_count,
// locked_until... are never sent, even by mistake.
const PUBLIC_FIELDS = 'id, name, email, role, address, latitude, longitude, profile_picture';

async function getProfile(userId) {
    const [rows] = await db.execute(`SELECT ${PUBLIC_FIELDS} FROM users WHERE id = ?`, [userId]);
    if (rows.length === 0) throw new HttpError(404, 'User not found.');
    return rows[0];
}

// GET /api/users/profile
router.get('/profile', verifyToken, asyncHandler(async (req, res) => {
    res.json(await getProfile(req.user.id));
}));

// PUT /api/users/profile  body: any of { name, address, latitude, longitude, password + current_password }
// Only the fields that are sent are changed. role and email can NOT be changed here
// (mass-assignment protection: we pick allowed fields, we never copy req.body into SQL).
router.put('/profile', verifyToken, asyncHandler(async (req, res) => {
    const body = req.body || {};
    const sets = [];
    const values = [];
    const changed = [];

    if (body.name !== undefined) {
        sets.push('name = ?');
        values.push(v.str(body.name, 'Name', { min: 2, max: 100 }));
        changed.push('name');
    }
    if (body.address !== undefined) {
        sets.push('address = ?');
        values.push(v.str(body.address, 'Address', { max: 255, optional: true }));
        changed.push('address');
    }
    if (body.latitude !== undefined || body.longitude !== undefined) {
        const lat = v.coordinate(body.latitude, 'latitude', 90);
        const lng = v.coordinate(body.longitude, 'longitude', 180);
        if ((lat === null) !== (lng === null)) throw new HttpError(400, 'Send both latitude and longitude.');
        sets.push('latitude = ?', 'longitude = ?');
        values.push(lat, lng);
        changed.push('location');
    }

    let passwordChanged = false;
    if (body.password !== undefined && body.password !== '') {
        const newPlain = v.newPassword(body.password, 'New password');
        // re-authentication: someone who picks up an unlocked phone cannot change the password
        const [rows] = await db.execute('SELECT password_hash FROM users WHERE id = ?', [req.user.id]);
        const ok = typeof body.current_password === 'string' && rows.length > 0 &&
            await password.verify(body.current_password, rows[0].password_hash);
        if (!ok) {
            await audit(req, 'user.password_change_failed');
            throw new HttpError(401, 'Current password is incorrect.');
        }
        if (await password.verify(newPlain, rows[0].password_hash)) {
            throw new HttpError(400, 'The new password must be different from the current one.');
        }
        sets.push('password_hash = ?');
        values.push(await password.hash(newPlain));
        passwordChanged = true;
        changed.push('password');
    }

    if (sets.length === 0) throw new HttpError(400, 'Nothing to update.');

    values.push(req.user.id);
    await db.execute(`UPDATE users SET ${sets.join(', ')} WHERE id = ?`, values);

    if (passwordChanged) {
        // a password change kicks out every other device (maybe the attacker's)
        await db.execute('UPDATE sessions SET revoked = 1 WHERE user_id = ? AND id <> ?', [req.user.id, req.user.sessionHash]);
    }
    await audit(req, 'user.profile_update', { entity: 'user', entityId: req.user.id, details: { changed } });

    res.json({ message: 'Profile updated successfully.', user: await getProfile(req.user.id) });
}));

// POST /api/users/avatar  (multipart/form-data, field "avatar")
router.post('/avatar', verifyToken, avatarUpload, asyncHandler(async (req, res) => {
    const [rows] = await db.execute('SELECT profile_picture FROM users WHERE id = ?', [req.user.id]);
    const old = rows[0] && rows[0].profile_picture;

    await db.execute('UPDATE users SET profile_picture = ? WHERE id = ?', [req.savedFile.url, req.user.id]);
    await deleteUpload(old);
    await audit(req, 'user.avatar_update', { entity: 'user', entityId: req.user.id });

    res.json({ message: 'Profile picture updated.', profile_picture: req.savedFile.url });
}));

module.exports = router;
