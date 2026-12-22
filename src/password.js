const { randomBytes, scrypt, timingSafeEqual } = require('node:crypto');
const { promisify } = require('node:util');

const derive = promisify(scrypt);
const options = { N: 32768, r: 8, p: 3, maxmem: 64 * 1024 * 1024 };

async function hashPassword(password) {
  const salt = randomBytes(16).toString('hex');
  const key = await derive(password, salt, 64, options);
  return ['scrypt', salt, key.toString('hex')].join('$');
}

async function verifyPassword(password, hash) {
  const [method, salt, hex] = (hash || '').split('$');
  // Для невідомого логіна теж виконуємо scrypt, щоб зменшити різницю в часі відповіді.
  const key = await derive(password, salt || '0'.repeat(32), 64, options);
  return method === 'scrypt' && /^[a-f0-9]{128}$/.test(hex) &&
    timingSafeEqual(key, Buffer.from(hex, 'hex'));
}

module.exports = { hashPassword, verifyPassword };
