// MySQL ADMIN connection for the maintenance scripts only (never used by the API).
// The admin password is not stored in .env. XAMPP default = root with no password.
// Otherwise, in PowerShell:  $env:DB_ADMIN_PASSWORD="..."; npm run <script>
const path = require('path');
const mysql = require('mysql2/promise');
require('dotenv').config({ path: path.join(__dirname, '..', '.env'), quiet: true });

module.exports = (extra = {}) => mysql.createConnection({
    host: process.env.DB_HOST || 'localhost',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_ADMIN_USER || 'root',
    password: process.env.DB_ADMIN_PASSWORD || '',
    database: process.env.DB_NAME || 'pharma_db',
    ...extra,
});
