// Safe image upload.
// - the file is first kept in memory (max 2 MB), never written with the client's name
// - its REAL type is detected from the first bytes ("magic numbers"); the extension
//   and the Content-Type sent by the client are ignored because they can be faked
//   (e.g. a PHP/HTML/EXE file renamed "photo.jpg")
// - it is saved with a random, unguessable name in a folder outside the public site
const crypto = require('crypto');
const fs = require('fs/promises');
const path = require('path');
const multer = require('multer');
const env = require('../config/env');
const { HttpError } = require('../utils/httpError');

const MAX_BYTES = 2 * 1024 * 1024;

const upload = multer({
    storage: multer.memoryStorage(),
    limits: { fileSize: MAX_BYTES, files: 1, fields: 0 },
});

function detectImageType(buf) {
    if (buf.length >= 3 && buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) return 'jpg';
    if (buf.length >= 8 && buf.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return 'png';
    if (buf.length >= 12 && buf.toString('ascii', 0, 4) === 'RIFF' && buf.toString('ascii', 8, 12) === 'WEBP') return 'webp';
    return null;
}

// middleware: parses the "avatar" field, validates it, saves it, sets req.savedFile
function avatarUpload(req, res, next) {
    upload.single('avatar')(req, res, async (err) => {
        try {
            if (err) {
                if (err.code === 'LIMIT_FILE_SIZE') throw new HttpError(400, 'Image too large (max 2 MB).');
                throw new HttpError(400, 'Invalid upload.');
            }
            if (!req.file) throw new HttpError(400, 'No image file uploaded (field name: avatar).');

            const type = detectImageType(req.file.buffer);
            if (!type) throw new HttpError(400, 'Only real JPG, PNG or WEBP images are allowed.');

            await fs.mkdir(env.uploadDir, { recursive: true });
            const filename = `${crypto.randomBytes(16).toString('hex')}.${type}`;
            await fs.writeFile(path.join(env.uploadDir, filename), req.file.buffer, { flag: 'wx' });

            req.savedFile = { filename, url: `/uploads/${filename}` };
            req.file.buffer = null; // free memory
            next();
        } catch (e) {
            next(e);
        }
    });
}

async function deleteUpload(url) {
    if (!url || !url.startsWith('/uploads/')) return;
    const name = path.basename(url); // basename(): blocks "../../" path traversal
    await fs.unlink(path.join(env.uploadDir, name)).catch(() => {});
}

module.exports = { avatarUpload, deleteUpload };
