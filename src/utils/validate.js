// Input validation: every value coming from the client is checked for TYPE, LENGTH and RANGE
// before it reaches the database. Unknown/invalid input -> 400, never a crash.
const { HttpError } = require('./httpError');

const bad = (msg) => new HttpError(400, msg);

function str(value, field, { min = 0, max = 255, optional = false } = {}) {
    if (value === undefined || value === null || value === '') {
        if (optional) return null;
        throw bad(`${field} is required.`);
    }
    if (typeof value !== 'string') throw bad(`${field} must be text.`);
    const v = value.trim();
    if (v.length < min) throw bad(`${field} must be at least ${min} characters.`);
    if (v.length > max) throw bad(`${field} must be at most ${max} characters.`);
    // refuse invisible control characters (log injection, weird display bugs)
    if (/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/.test(v)) throw bad(`${field} contains invalid characters.`);
    return v;
}

function int(value, field, { min = 0, max = 1e6 } = {}) {
    const n = typeof value === 'string' && value.trim() !== '' ? Number(value) : value;
    if (typeof n !== 'number' || !Number.isInteger(n)) throw bad(`${field} must be a whole number.`);
    if (n < min || n > max) throw bad(`${field} must be between ${min} and ${max}.`);
    return n;
}

function money(value, field, { max = 1e6 } = {}) {
    const n = typeof value === 'string' && value.trim() !== '' ? Number(value) : value;
    if (typeof n !== 'number' || !Number.isFinite(n)) throw bad(`${field} must be a number.`);
    if (n < 0 || n > max) throw bad(`${field} must be between 0 and ${max}.`);
    if (Math.abs(Math.round(n * 100) - n * 100) > 1e-6) {
        throw bad(`${field} can have at most 2 decimals.`);
    }
    return Math.round(n * 100) / 100;
}

function id(value, field = 'id') {
    return int(value, field, { min: 1, max: 2147483647 });
}

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
function email(value) {
    const v = str(value, 'Email', { max: 150 }).toLowerCase();
    if (!EMAIL_RE.test(v)) throw bad('Invalid email address.');
    return v;
}

// Password policy: 8+ chars, at least one letter and one digit, max 72 bytes (bcrypt limit:
// anything after 72 bytes would be silently ignored, so we refuse it instead).
function newPassword(value, field = 'Password') {
    if (typeof value !== 'string' || value.length === 0) throw bad(`${field} is required.`);
    if (value.length < 8) throw bad(`${field} must be at least 8 characters.`);
    if (Buffer.byteLength(value, 'utf8') > 72) throw bad(`${field} is too long (max 72 bytes).`);
    if (!/[A-Za-z]/.test(value) || !/[0-9]/.test(value)) {
        throw bad(`${field} must contain at least one letter and one number.`);
    }
    return value;
}

function coordinate(value, field, limit) {
    if (value === null || value === '' || value === undefined) return null;
    const n = typeof value === 'string' ? Number(value) : value;
    if (typeof n !== 'number' || !Number.isFinite(n) || n < -limit || n > limit) throw bad(`Invalid ${field}.`);
    return n;
}

module.exports = { str, int, money, id, email, newPassword, coordinate };
