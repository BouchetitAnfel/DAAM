const crypto = require('crypto');


function requestId(req, res, next) {
    req.id = crypto.randomUUID();
    res.setHeader('X-Request-Id', req.id);
    next();
}

function notFound(req, res) {
    res.status(404).json({ error: 'Route not found.', message: 'Route not found.' });
}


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
