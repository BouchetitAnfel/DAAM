# Pharma API – Security design

This document explains every security measure in the backend: **what** was done, **why**, and
**what role it plays in a real application**. Each measure is linked to the attack it stops.

---

## 0. Quick start

```powershell
npm install
npm run init-env          # creates .env with new random secrets
npm run gen-cert          # creates a new HTTPS certificate (prints its fingerprint)
npm run setup-db          # creates tables + the restricted MySQL account (XAMPP MySQL must run)
npm run create-pharmacist -- --name "Dr X" --email x@pharma.dz
npm start                 # https://localhost:3000/api/health
```

---

## 1. Project structure

```
src/
  server.js              starts HTTPS, checks the DB, graceful shutdown
  app.js                 middleware order: request id -> security headers -> CORS -> log -> body -> rate limit -> routes -> errors
  config/env.js          reads + validates .env (refuses to start with missing/weak secrets)
  config/db.js           MySQL pool with the restricted account
  middleware/auth.js     tokens + server-side sessions + role checks
  middleware/rateLimit.js
  middleware/upload.js   safe image upload
  middleware/errorHandler.js
  routes/                auth, products, orders, users
  utils/                 validation, passwords, audit log, errors
scripts/                 admin tools (run on the server, never exposed through the API)
database/migrations/     versioned SQL changes
```

**Why:** in the old version security code was copied in every route (secret in 2 places, two
bcrypt libraries, session middleware declared in the wrong place). One place per concern means
one place to review and no forgotten copy. In real teams this is what makes a security review possible.

---

## 2. Secrets management

| Before | After |
|---|---|
| JWT secret, session secret, DB login written in the code | Everything in `.env`, generated randomly by `npm run init-env` |
| `certs/key.pem` committed in git | Keys and `.env` in `.gitignore`, removed from git, **new** key generated |
| DB login = `root` with no password | Dedicated account `pharma_app` with a random 32-char password |

- `src/config/env.js` **refuses to start** if a secret is missing or shorter than 32 characters,
  and refuses `USE_HTTPS=false` in production.
- **Why:** anyone who reads the code (GitHub, a classmate, a leaked laptop) would have had the
  key to sign *pharmacist* tokens and the private TLS key. The old key is in the git history,
  so it is considered burnt: that is why a new certificate was generated.
- **Real life:** secrets come from environment variables or a vault (AWS Secrets Manager,
  HashiCorp Vault, Kubernetes secrets). Each environment (dev, test, prod) has different
  secrets, and they are rotated when someone leaves the team.

---

## 3. Authentication & passwords

| Measure | Attack stopped |
|---|---|
| **bcrypt, cost 12** (was 10) | Database leak -> passwords cannot be reversed; each guess costs ~250 ms |
| **Auto re-hash** on login when the hash is older/weaker | Old accounts are upgraded silently, no reset needed |
| **Password policy**: 8+ chars, a letter and a digit, max 72 bytes | Trivial passwords; bcrypt silently ignores bytes after 72, so we refuse them |
| **Same message** "Invalid email or password" for unknown email or bad password | Account enumeration (finding who is a client) |
| **Dummy bcrypt check** when the email doesn't exist | Timing attack: without it, unknown emails answer faster |
| **Email normalised** (trim + lowercase) | `Ali@x.com` and `ali@x.com` becoming two accounts |
| **Current password required** to change the password | Someone who picks up an unlocked phone |
| **All other devices logged out** after a password change | An attacker who already stole a session keeps no access |

**Real life:** this is the OWASP "Authentication Cheat Sheet" baseline. Banks and health apps
add MFA (SMS/TOTP code) on top; that would be the next step here.

---

## 4. Authorization (who can do what)

- **Public registration always creates a `client`.** The old API accepted `"role":"pharmacist"`
  from the app: anyone could become a pharmacist and change prices or delete stock.
  Pharmacists are now created only by an admin on the server: `npm run create-pharmacist`.
- **Role read from the database on every request**, not trusted from the token. If a pharmacist
  is demoted or the account deleted, it takes effect immediately.
- **`requireRole('pharmacist')`** protects product creation/update/delete.
- **IDOR protection:** `GET /api/orders/:id` uses `WHERE id = ? AND user_id = ?`. Changing the number
  in the URL never shows someone else's order (answer is 404, so it doesn't even confirm it exists).
- **Mass-assignment protection:** profile update picks allowed fields one by one; sending
  `"role"` or `"email"` in the body does nothing.

**Real life:** "Broken access control" is #1 in the OWASP Top 10. Most real data leaks are a user
reading or changing data that isn't theirs, not clever hacking.

---

## 5. Tokens & sessions

How it works:
1. At login, the server creates a random 256-bit session id and stores **its SHA-256 hash**
   in the `sessions` table (with device, IP, creation time, expiry).
2. The app receives a **JWT** signed with HS256 containing that id (`jti`), the user id (`sub`),
   an issuer and an audience.
3. On every request the server checks: signature, algorithm (only HS256, so `alg: none` and
   algorithm-swap tricks fail), issuer, audience, expiry, **and** that the session row exists,
   isn't revoked, isn't expired and was used in the last 30 minutes.

| Feature | Why |
|---|---|
| Idle timeout 30 min, absolute 8 h | A forgotten logged-in phone doesn't stay open forever |
| Logout revokes the session in DB | A plain JWT stays valid until it expires even after "logout"; ours dies instantly |
| `logout-all`, list devices, revoke one device | Lost/stolen phone |
| Max 5 sessions per user | Limits damage from leaked tokens, oldest are revoked |
| Only the hash of the session id in DB | A database dump does not contain usable tokens |
| Expired sessions cleaned every hour | The table doesn't grow forever |

`express-session` (cookies) was removed: a mobile app sends a token, not cookies, and its default
memory store loses everything on restart and leaks memory. The `sessions` table **is** the session
system, and it survives restarts.

**Real life:** this "JWT + server-side session" design is what you need whenever you must be able to
log someone out instantly (banking, health, admin panels). Big systems often add short access
tokens (5–15 min) plus a refresh token.

---

## 6. Brute force & abuse protection

| Layer | Limit |
|---|---|
| Whole API | 300 requests / 15 min / IP |
| Login | 10 attempts / 15 min per IP + email |
| Registration | 5 accounts / hour / IP |
| **Account lockout (in DB)** | 5 wrong passwords -> account locked 15 min, survives restarts |
| Request body | JSON only, max 20 KB |
| Slow clients | headers must arrive in 20 s, whole request in 30 s (slowloris) |
| `trust proxy` | Off by default; the old setting let anyone fake their IP with `X-Forwarded-For` and dodge limits |

**Real life:** without this a bot can try millions of passwords. Behind several servers you store
the counters in Redis so limits are shared; big services add a WAF/CDN (Cloudflare) in front.

---

## 7. SQL injection & input validation

- **Prepared statements everywhere** (`db.execute` with `?`): values are sent separately from the
  SQL, so `' OR 1=1 --` is searched as text, not executed.
- `multipleStatements: false` on the API connection: a query can never hide a second query.
- **Validation of every input** (`src/utils/validate.js`): type, length, range, max 2 decimals for
  prices, ids must be positive integers, no control characters.
- **LIKE wildcards escaped:** typing `%` searches for a `%`, it doesn't match the whole table.
- **Search row limit:** 20 by default, 50 max, with pagination; search text cut at 100 characters.
- **Database CHECK constraints:** price/stock can never be negative, order quantity must be > 0,
  even if a future bug skips validation (defence in depth).

**Real life:** injection is in the OWASP Top 10. Row limits protect against data scraping and
against one request loading the whole table and slowing the server for everyone.

---

## 8. Orders (business logic security)

- The app sends only `product_id` + `quantity`. **Prices always come from the database**:
  a modified app sending `price: 0` changes nothing.
- Quantities must be 1–100, max 50 lines; the same product twice is merged.
- **Transaction + `SELECT … FOR UPDATE`:** two clients buying the last box at the same time
  cannot both succeed (no overselling); rows are locked in id order so two orders can't deadlock.
- Totals calculated in cents to avoid float rounding errors (0.1 + 0.2 ≠ 0.3).
- The old version accepted **negative quantities**, which *added* stock and *lowered* the total.

**Real life:** these "logic" bugs are not found by scanners and are some of the most expensive
(free products, negative invoices).

---

## 9. File upload (profile picture)

| Measure | Attack stopped |
|---|---|
| Max 2 MB, 1 file, no extra fields | Filling the disk / memory |
| **Real type checked from the file's first bytes** (JPG/PNG/WEBP signatures) | A script or HTML page renamed `photo.jpg` (the extension and Content-Type are chosen by the attacker) |
| **Random 128-bit file name** | Guessing other users' pictures; overwriting files; `../` path tricks |
| Stored in `uploads/`, outside the code folder, served as static files only | An uploaded file can never be executed |
| `X-Content-Type-Options: nosniff` | The browser "guessing" a file is HTML and running it |
| Old picture deleted | Personal photos left behind forever |

**Real life:** files go to object storage (S3) behind a CDN, are re-encoded (which also strips
GPS location from the photo's EXIF data) and often virus-scanned.

---

## 10. HTTPS / TLS

- The API only listens on HTTPS, **TLS 1.2 minimum** (1.0/1.1 are broken).
- **HSTS** header: browsers refuse to ever use plain HTTP for this site.
- New certificate (`npm run gen-cert`): elliptic-curve key, valid for `localhost`, the Android
  emulator (`10.0.2.2`) and the PC's LAN IPs (physical phone).
- The script prints the certificate **fingerprint** for **certificate pinning** in Flutter: the app
  accepts only this exact certificate, so a fake Wi-Fi hotspot cannot intercept traffic.

**Real life:** a certificate from a trusted authority (Let's Encrypt, free and auto-renewed),
often terminated at nginx or a load balancer. Pinning is used by banking and health apps.

---

## 11. Database least privilege

The API connects as `pharma_app`, which can only:

| Table | Rights |
|---|---|
| users | SELECT, INSERT, UPDATE **only** name, password, address, location, picture, lockout columns |
| products | SELECT, INSERT, UPDATE, DELETE |
| orders | SELECT, INSERT (no changing or deleting orders) |
| order_items | SELECT, INSERT |
| sessions | SELECT, INSERT, UPDATE, DELETE |
| audit_logs | SELECT, INSERT (**append-only**) |

Verified: as `pharma_app`, `UPDATE users SET role='pharmacist'`, `DELETE FROM audit_logs`,
`DROP TABLE products`, reading `mysql.user` or another database are all **refused by MySQL**.

**Why:** if the API is ever compromised, the attacker is stuck with these rights: no promoting
themselves, no erasing logs, no dropping tables, no access to your other XAMPP databases.
**Real life:** "principle of least privilege", required by every security standard (ISO 27001, PCI-DSS).
Schema changes are done by a separate admin account (`npm run setup-db`), never by the running app.

---

## 12. Audit log

Table `audit_logs`: who, what, when, from which IP. Recorded: registrations, logins, failed logins,
lockouts, logouts, password changes, profile and picture changes, product create/update (with old
and new values)/delete, orders, admin actions. Append-only for the API.

**Real life:** a pharmacy must be able to answer "who changed the price of this medicine?" or
"which account placed this order?". Logs are used for investigations, fraud detection and legal
compliance (health-data laws require traceability).

---

## 13. Errors, headers, logs, privacy

- **Errors:** the client gets a generic message + a request id; full details (SQL errors, stack
  traces) go only to the server log. Before, `err.message` was sent to the client and revealed
  table names and SQL.
- **Helmet** security headers (HSTS, nosniff, frame denial, no referrer, CSP), `X-Powered-By` removed.
- **CORS** closed by default (a mobile app doesn't need it); allowed websites listed in `CORS_ORIGINS`.
- **Logs don't contain search terms**: in a pharmacy, what someone searches is health data.
- **Health check** `/api/health` says "ok" and nothing else (the old `/api/test` exposed DB status).
- Responses never include `password_hash` or lockout columns (explicit column lists).
- **Dependencies:** express upgraded (4.16 -> 4.22), morgan upgraded, unused packages removed
  (pug, bcrypt, cookie-parser, express-session…). `npm audit`: **0 vulnerabilities**.

---

## 14. What a production deployment would still add

- MFA for pharmacists; email verification and password reset by email
- Redis store for rate limits; WAF/CDN in front
- Real certificate (Let's Encrypt) behind nginx; automatic renewal
- Centralised logs + alerts (many failed logins, many 500 errors)
- Encrypted database backups; encryption of personal data at rest
- Regular `npm audit` / Dependabot, and a penetration test before launch
