const express = require('express');
const db = require('../config/db');
const v = require('../utils/validate');
const audit = require('../utils/audit');
const { HttpError, asyncHandler } = require('../utils/httpError');
const { verifyToken, requireRole } = require('../middleware/auth');

const router = express.Router();
const pharmacistOnly = [verifyToken, requireRole('pharmacist')];

// Search row limit: a client can never pull the whole table in one request.
const DEFAULT_LIMIT = 20;
const MAX_LIMIT = 50;

function readProduct(body = {}) {
    return {
        name: v.str(body.name, 'Name', { min: 1, max: 150 }),
        description: v.str(body.description, 'Description', { max: 2000, optional: true }) || '',
        price: v.money(body.price, 'Price', { max: 1000000 }),
        quantity: v.int(body.quantity, 'Quantity', { min: 0, max: 1000000 }),
    };
}

// GET /api/products?search=&limit=&page=
router.get('/', verifyToken, asyncHandler(async (req, res) => {
    const q = req.query;
    // a query param sent twice arrives as an array -> refuse anything that is not a string
    const search = typeof q.search === 'string' ? q.search.trim().slice(0, 100) : '';
    const limit = q.limit === undefined ? DEFAULT_LIMIT : v.int(q.limit, 'limit', { min: 1, max: MAX_LIMIT });
    const page = q.page === undefined ? 1 : v.int(q.page, 'page', { min: 1, max: 10000 });
    const offset = (page - 1) * limit;

    let rows;
    if (search) {
        // escape LIKE wildcards: a user typing "%" must not match everything
        const pattern = `%${search.replace(/[\\%_]/g, '\\$&')}%`;
        [rows] = await db.execute(
            `SELECT id, name, description, price, quantity FROM products
             WHERE name LIKE ? OR description LIKE ?
             ORDER BY name LIMIT ? OFFSET ?`,
            [pattern, pattern, String(limit), String(offset)]
        );
    } else {
        [rows] = await db.execute(
            'SELECT id, name, description, price, quantity FROM products ORDER BY name LIMIT ? OFFSET ?',
            [String(limit), String(offset)]
        );
    }
    res.json(rows);
}));

// GET /api/products/:id
router.get('/:id', verifyToken, asyncHandler(async (req, res) => {
    const id = v.id(req.params.id);
    const [rows] = await db.execute(
        'SELECT id, name, description, price, quantity FROM products WHERE id = ?',
        [id]
    );
    if (rows.length === 0) throw new HttpError(404, 'Product not found.');
    res.json(rows[0]);
}));

// POST /api/products (pharmacist)
router.post('/', ...pharmacistOnly, asyncHandler(async (req, res) => {
    const p = readProduct(req.body);
    const [result] = await db.execute(
        'INSERT INTO products (name, description, price, quantity) VALUES (?, ?, ?, ?)',
        [p.name, p.description, p.price, p.quantity]
    );
    await audit(req, 'product.create', { entity: 'product', entityId: result.insertId, details: p });
    res.status(201).json({ id: result.insertId, ...p });
}));

// PUT /api/products/:id (pharmacist)
router.put('/:id', ...pharmacistOnly, asyncHandler(async (req, res) => {
    const id = v.id(req.params.id);
    const p = readProduct(req.body);

    const [before] = await db.execute('SELECT name, description, price, quantity FROM products WHERE id = ?', [id]);
    if (before.length === 0) throw new HttpError(404, 'Product not found.');

    await db.execute(
        'UPDATE products SET name = ?, description = ?, price = ?, quantity = ? WHERE id = ?',
        [p.name, p.description, p.price, p.quantity, id]
    );
    // keep the old AND new values: who changed the price of what, and from how much
    await audit(req, 'product.update', { entity: 'product', entityId: id, details: { before: before[0], after: p } });
    res.json({ message: 'Product updated successfully.' });
}));

// DELETE /api/products/:id (pharmacist)
router.delete('/:id', ...pharmacistOnly, asyncHandler(async (req, res) => {
    const id = v.id(req.params.id);
    try {
        const [result] = await db.execute('DELETE FROM products WHERE id = ?', [id]);
        if (result.affectedRows === 0) throw new HttpError(404, 'Product not found.');
    } catch (err) {
        if (err.code === 'ER_ROW_IS_REFERENCED_2') {
            throw new HttpError(409, 'This product appears in client orders and cannot be deleted. Set its quantity to 0 instead.');
        }
        throw err;
    }
    await audit(req, 'product.delete', { entity: 'product', entityId: id });
    res.json({ message: 'Product deleted successfully.' });
}));

module.exports = router;
