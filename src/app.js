const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const morgan = require('morgan');
const env = require('./config/env');
const { apiLimiter } = require('./middleware/rateLimit');
const { requestId, notFound, errorHandler } = require('./middleware/errorHandler');

const app = express();

// Only trust X-Forwarded-For when a real reverse proxy (nginx...) is in front.
// Trusting it otherwise lets anyone fake their IP and escape the rate limits.
app.set('trust proxy', env.trustProxy);
app.disable('x-powered-by'); // don't advertise "Express" to attackers

app.use(requestId);

// Security headers (HSTS, nosniff, frame denial, no referrer, CSP...)
app.use(helmet({
    strictTransportSecurity: env.https.enabled ? { maxAge: 31536000, includeSubDomains: true } : false,
}));

// CORS: a mobile app does not need it. Only the website origins listed in
// CORS_ORIGINS may call the API from a browser; by default, none.
app.use(cors({
    origin: (origin, cb) => cb(null, !origin ? false : env.corsOrigins.includes(origin)),
    methods: ['GET', 'POST', 'PUT', 'DELETE'],
    allowedHeaders: ['Content-Type', 'Authorization'],
}));

// Request log WITHOUT the query string: searches in a pharmacy app are health data
// ("HIV test", "pregnancy test"...) and must not end up in log files.
morgan.token('path', (req) => req.originalUrl.split('?')[0]);
morgan.token('rid', (req) => req.id);
app.use(morgan(':date[iso] :method :path :status :response-time ms - :rid'));

// Bodies: JSON only, max 20 KB (huge bodies are a cheap way to overload a server)
app.use(express.json({ limit: '20kb', strict: true }));

app.use('/api', apiLimiter);

// Profile pictures: random names, served as plain files (never executed),
// no directory listing, nosniff so the browser never "guesses" another type.
app.use('/uploads', express.static(env.uploadDir, {
    index: false,
    dotfiles: 'deny',
    setHeaders: (res) => res.setHeader('Content-Disposition', 'inline'),
}));

app.use('/api/auth', require('./routes/auth'));
app.use('/api/products', require('./routes/products'));
app.use('/api/orders', require('./routes/orders'));
app.use('/api/users', require('./routes/users'));

// Health check: says "alive", reveals nothing about the database or versions
app.get('/api/health', (req, res) => res.json({ status: 'ok' }));

app.use(notFound);
app.use(errorHandler);

module.exports = app;
