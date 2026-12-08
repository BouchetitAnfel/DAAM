// Rate limiting: caps how many requests one client can send.
// Stops brute-force password guessing, account-creation spam, scraping and
// simple denial-of-service floods.
// NOTE: the default store is in memory (fine for one server). With several
// servers in production you plug a shared store (Redis) so limits are global.
const { rateLimit, ipKeyGenerator } = require('express-rate-limit');

const message = (text) => ({ error: text, message: text });

// every API route: 300 requests / 15 min / IP
const apiLimiter = rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 300,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    message: message('Too many requests. Please slow down.'),
});

// login: 10 attempts / 15 min per IP + email (the per-account lock in the DB comes on top)
const loginLimiter = rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 10,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    keyGenerator: (req) => `${ipKeyGenerator(req.ip)}|${String((req.body && req.body.email) || '').toLowerCase()}`,
    message: message('Too many login attempts. Try again in 15 minutes.'),
});

// account creation: 5 / hour / IP
const registerLimiter = rateLimit({
    windowMs: 60 * 60 * 1000,
    limit: 5,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    message: message('Too many accounts created from this network. Try again later.'),
});

module.exports = { apiLimiter, loginLimiter, registerLimiter };
