const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const morgan = require('morgan');
const env = require('./config/env');
const { apiLimiter } = require('./middleware/rateLimit');
const { requestId, notFound, errorHandler } = require('./middleware/errorHandler');

const app = express();


app.set('trust proxy', env.trustProxy);
app.disable('x-powered-by');

app.use(requestId);

app.use(helmet({
    strictTransportSecurity: env.https.enabled ? { maxAge: 31536000, includeSubDomains: true } : false,
}));


app.use(cors({
    origin: (origin, cb) => cb(null, !origin ? false : env.corsOrigins.includes(origin)),
    methods: ['GET', 'POST', 'PUT', 'DELETE'],
    allowedHeaders: ['Content-Type', 'Authorization'],
}));

morgan.token('path', (req) => req.originalUrl.split('?')[0]);
morgan.token('rid', (req) => req.id);
app.use(morgan(':date[iso] :method :path :status :response-time ms - :rid'));

app.use(express.json({ limit: '20kb', strict: true }));

app.use('/api', apiLimiter);


app.use('/uploads', express.static(env.uploadDir, {
    index: false,
    dotfiles: 'deny',
    setHeaders: (res) => res.setHeader('Content-Disposition', 'inline'),
}));

app.use('/api/auth', require('./routes/auth'));
app.use('/api/products', require('./routes/products'));
app.use('/api/orders', require('./routes/orders'));
app.use('/api/users', require('./routes/users'));

app.get('/api/health', (req, res) => res.json({ status: 'ok' }));

app.use(notFound);
app.use(errorHandler);

module.exports = app;
