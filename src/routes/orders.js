const express = require('express');
const db = require('../config/db');
const v = require('../utils/validate');
const audit = require('../utils/audit');
const { HttpError, asyncHandler } = require('../utils/httpError');
const { verifyToken } = require('../middleware/auth');

const router = express.Router();

const MAX_LINES = 50;       // max different products per order
const MAX_QTY = 100;        // max units of one product per order

// Reads the cart sent by the app. ONLY product ids and quantities are taken:
// prices always come from the database (a modified app could send price: 0).
function readCart(items) {
    if (!Array.isArray(items) || items.length === 0) throw new HttpError(400, 'Cart cannot be empty.');
    if (items.length > MAX_LINES) throw new HttpError(400, `At most ${MAX_LINES} different products per order.`);

    const merged = new Map(); // same product twice -> one line
    for (const item of items) {
        if (!item || typeof item !== 'object') throw new HttpError(400, 'Invalid cart item.');
        const productId = v.id(item.product_id, 'product_id');
        const qty = v.int(item.quantity, 'quantity', { min: 1, max: MAX_QTY });
        merged.set(productId, (merged.get(productId) || 0) + qty);
    }
    for (const qty of merged.values()) {
        if (qty > MAX_QTY) throw new HttpError(400, `At most ${MAX_QTY} units of one product per order.`);
    }
    // lock rows always in the same order (by id) -> two orders at once cannot deadlock
    return [...merged.entries()].sort((a, b) => a[0] - b[0]).map(([product_id, quantity]) => ({ product_id, quantity }));
}

// POST /api/orders  body: { items: [ { product_id, quantity } ] }
router.post('/', verifyToken, asyncHandler(async (req, res) => {
    const items = readCart((req.body || {}).items);

    const conn = await db.getConnection();
    try {
        // transaction: stock check + order + stock decrease happen all together or not at all
        await conn.beginTransaction();

        let total = 0;
        const lines = [];
        for (const item of items) {
            const [rows] = await conn.execute(
                'SELECT name, price, quantity FROM products WHERE id = ? FOR UPDATE', // lock the row: no overselling
                [item.product_id]
            );
            if (rows.length === 0) throw new HttpError(400, `Product ${item.product_id} not found.`);
            if (rows[0].quantity < item.quantity) throw new HttpError(409, `Not enough stock for "${rows[0].name}".`);

            const unitPrice = Number(rows[0].price);
            total += Math.round(unitPrice * 100) * item.quantity; // in cents: no float rounding errors
            lines.push({ ...item, unit_price: unitPrice });
        }

        const totalPrice = (total / 100).toFixed(2);
        const [order] = await conn.execute(
            "INSERT INTO orders (user_id, total_price, status) VALUES (?, ?, 'confirmed')",
            [req.user.id, totalPrice]
        );

        for (const line of lines) {
            await conn.execute(
                'INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES (?, ?, ?, ?)',
                [order.insertId, line.product_id, line.quantity, line.unit_price]
            );
            await conn.execute(
                'UPDATE products SET quantity = quantity - ? WHERE id = ?',
                [line.quantity, line.product_id]
            );
        }

        await conn.commit();
        await audit(req, 'order.create', { entity: 'order', entityId: order.insertId, details: { total: totalPrice, lines: lines.length } });
        res.status(201).json({ message: 'Order placed successfully.', order_id: order.insertId, total_price: totalPrice });
    } catch (err) {
        await conn.rollback();
        throw err;
    } finally {
        conn.release();
    }
}));

async function loadItems(orderIds) {
    if (orderIds.length === 0) return new Map();
    const placeholders = orderIds.map(() => '?').join(',');
    const [items] = await db.execute(
        `SELECT oi.order_id, oi.product_id, p.name, oi.quantity, oi.unit_price
         FROM order_items oi JOIN products p ON p.id = oi.product_id
         WHERE oi.order_id IN (${placeholders})`,
        orderIds
    );
    const byOrder = new Map();
    for (const { order_id, ...item } of items) {
        if (!byOrder.has(order_id)) byOrder.set(order_id, []);
        byOrder.get(order_id).push(item);
    }
    return byOrder;
}

// GET /api/orders -> MY orders only (the user id comes from the session, never from the URL)
router.get('/', verifyToken, asyncHandler(async (req, res) => {
    const [orders] = await db.execute(
        'SELECT id, total_price, status, order_date FROM orders WHERE user_id = ? ORDER BY order_date DESC LIMIT 100',
        [req.user.id]
    );
    const items = await loadItems(orders.map((o) => o.id));
    res.json(orders.map((o) => ({ ...o, items: items.get(o.id) || [] })));
}));

// GET /api/orders/:id -> one of MY orders.
// "AND user_id = ?" blocks IDOR: changing the number in the URL to read someone else's order.
router.get('/:id', verifyToken, asyncHandler(async (req, res) => {
    const id = v.id(req.params.id);
    const [orders] = await db.execute(
        'SELECT id, total_price, status, order_date FROM orders WHERE id = ? AND user_id = ?',
        [id, req.user.id]
    );
    if (orders.length === 0) throw new HttpError(404, 'Order not found.'); // 404, not 403: don't confirm it exists
    const items = await loadItems([id]);
    res.json({ ...orders[0], items: items.get(id) || [] });
}));

module.exports = router;
