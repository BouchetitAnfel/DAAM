const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const env = require('../config/env');

const hash = (plain) => bcrypt.hash(plain, env.auth.bcryptRounds);
const verify = (plain, hashed) => bcrypt.compare(plain, hashed);

// true when an old hash was made with fewer rounds than today's setting
// -> we re-hash it at the next successful login (silent security upgrade).
function needsRehash(hashed) {
    try {
        return bcrypt.getRounds(hashed) < env.auth.bcryptRounds;
    } catch {
        return true;
    }
}

// Used when the email does not exist: we still run a bcrypt comparison so the
// response takes the same time. Otherwise an attacker could measure response
// times to discover which emails have an account.
const DUMMY_HASH = bcrypt.hashSync(crypto.randomBytes(16).toString('hex'), env.auth.bcryptRounds);

module.exports = { hash, verify, needsRehash, DUMMY_HASH };
