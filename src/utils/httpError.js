// An error that is SAFE to show to the client (status + message we chose ourselves).
// Any other error is treated as internal: logged on the server, hidden from the client.
class HttpError extends Error {
    constructor(status, message) {
        super(message);
        this.status = status;
        this.expose = true;
    }
}

// Express 4 does not catch errors thrown in async functions -> wrap every async route.
const asyncHandler = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

module.exports = { HttpError, asyncHandler };
