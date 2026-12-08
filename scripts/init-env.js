// npm run init-env
// Creates .env from .env.example with freshly generated random secrets.
// Each installation (your PC, the production server...) gets its OWN secrets.
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const target = path.join(root, '.env');

if (fs.existsSync(target) && !process.argv.includes('--force')) {
    console.log('.env already exists (use --force to regenerate: every user will be logged out).');
    process.exit(0);
}

const rand = (bytes) => crypto.randomBytes(bytes).toString('base64url');
const content = fs.readFileSync(path.join(root, '.env.example'), 'utf8')
    .replace(/^JWT_SECRET=.*$/m, `JWT_SECRET=${rand(48)}`)
    .replace(/^DB_PASSWORD=.*$/m, `DB_PASSWORD=${rand(24)}`);

fs.writeFileSync(target, content, { mode: 0o600 });
console.log('.env created with new random secrets. Next: npm run setup-db');
