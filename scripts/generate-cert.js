// npm run gen-cert
// Generates a NEW self-signed TLS certificate for development (certs/key.pem + certs/cert.pem)
// valid for localhost, the Android emulator (10.0.2.2) and this PC's LAN IPs (physical phone).
// It prints the certificate's SHA-256 fingerprint: put it in the Flutter app to PIN the
// certificate, so the app talks ONLY to this server (no man-in-the-middle).
// In production you use a certificate from a real authority (e.g. Let's Encrypt) instead.
const { execFileSync } = require('child_process');
const crypto = require('crypto');
const fs = require('fs');
const os = require('os');
const path = require('path');

function findOpenssl() {
    const candidates = [
        'openssl',
        'C:\\Program Files\\Git\\usr\\bin\\openssl.exe',
        'C:\\Program Files\\Git\\mingw64\\bin\\openssl.exe',
        'C:\\xampp\\apache\\bin\\openssl.exe',
    ];
    for (const c of candidates) {
        try {
            execFileSync(c, ['version'], { stdio: 'ignore' });
            return c;
        } catch { /* try next */ }
    }
    throw new Error('openssl not found (it comes with Git for Windows and XAMPP)');
}

const dir = path.join(__dirname, '..', 'certs');
fs.mkdirSync(dir, { recursive: true });

const lanIps = Object.values(os.networkInterfaces()).flat()
    .filter((i) => i && i.family === 'IPv4' && !i.internal).map((i) => i.address);
const sans = ['DNS:localhost', 'IP:127.0.0.1', 'IP:10.0.2.2', ...lanIps.map((ip) => `IP:${ip}`)];

const openssl = findOpenssl();
execFileSync(openssl, [
    'req', '-x509', '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:prime256v1', '-nodes',
    '-keyout', path.join(dir, 'key.pem'),
    '-out', path.join(dir, 'cert.pem'),
    '-days', '365',
    '-subj', '/CN=pharma-api-dev',
    '-addext', `subjectAltName=${sans.join(',')}`,
], { stdio: 'inherit' });

const pem = fs.readFileSync(path.join(dir, 'cert.pem'), 'utf8');
const der = Buffer.from(pem.replace(/-----[^-]+-----/g, '').replace(/\s+/g, ''), 'base64');
const fingerprint = crypto.createHash('sha256').update(der).digest('hex');

console.log(`\nCertificate created for: ${sans.join(', ')}`);
console.log(`SHA-256 fingerprint (for Flutter pinning):\n${fingerprint}`);
