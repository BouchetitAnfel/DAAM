const mysql = require('mysql2/promise');
const env = require('./env');

// The API connects with a DEDICATED low-privilege account (not root).
// That account can only read/write the rows of pharma_db; it cannot drop tables,
// create users, or touch the other databases on the server.
const pool = mysql.createPool({
    host: env.db.host,
    port: env.db.port,
    user: env.db.user,
    password: env.db.password,
    database: env.db.name,
    waitForConnections: true,
    connectionLimit: 10,
    charset: 'utf8mb4',
    multipleStatements: false,   // a single query can never contain a second hidden query
    dateStrings: false,
});

module.exports = pool;
