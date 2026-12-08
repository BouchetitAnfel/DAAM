const crypto = require('crypto');

// Gives every request an id; it is sent back in the X-Request-Id header and
// written in the server log, so a user's error report can be matched to the log line.
function requestId(req, res, next) {
    req.id = crypto.randomUUID();
    res.setHeader('X-Request-Id', req.id);
    next();
}

function notFound(req, res) {
    res.status(404).json({ error: 'Route not found.', message: 'Route not found.' });
}

// Central error handler.
// Expected errors (HttpError) -> their own message.
// Anything else (SQL error, bug...) -> full details in the SERVER log only;
// the client just gets "Server error" + the request id. Internal details
// (table names, SQL, file paths, stack traces) help attackers, so they never leave the server.
// eslint-disable-next-line no-unused-vars
function errorHandler(err, req, res, next) {
    let status = err.status || err.statusCode || 500;
    let msg;

    if (err.type === 'entity.too.large') { status = 413; msg = 'Request too large.'; }
    else if (err.type === 'entity.parse.failed') { status = 400; msg = 'Invalid JSON.'; }
    else if (err.expose && status < 500) { msg = err.message; }
    else { status = 500; msg = 'Server error.'; }

    if (status >= 500) {
        console.error(`[${new Date().toISOString()}] [${req.id}] ${req.method} ${req.path}`, err);
    }
    res.status(status).json({ error: msg, message: msg, requestId: req.id });
}

module.exports = { requestId, notFound, errorHandler };
