const mysql = require('mysql2/promise');
const { readFileSync } = require('node:fs');
const path = require('node:path');

const { DB_HOST, DB_PORT, DB_USER, DB_NAME, DB_PASSWORD } = process.env;
if (DB_HOST !== '127.0.0.1' || DB_NAME !== 'auto_workshop_web' ||
    DB_USER !== 'aw_web' || !DB_PASSWORD) {
  throw new Error('Перевірте локальні параметри БД у .env');
}

const pool = mysql.createPool({
  host: DB_HOST,
  port: Number(DB_PORT),
  database: DB_NAME,
  user: DB_USER,
  password: DB_PASSWORD,
  serverPublicKey: readFileSync(path.join(__dirname, '..', 'secrets', 'mysql-public.pem'), 'utf8'),
  connectionLimit: 5,
  dateStrings: true,
  charset: 'utf8mb4'
});

async function checkConnection() {
  const [[result]] = await pool.execute(
    'SELECT DATABASE() AS db, CURRENT_USER() AS account, COUNT(*) AS users FROM web_user'
  );
  if (result.db !== DB_NAME || result.account !== 'aw_web@localhost' || !result.users) {
    throw new Error('Перевірте вебкопію та її користувачів.');
  }
}

async function findUser(login) {
  const [rows] = await pool.execute(
    'SELECT UserID, PasswordHash, Role, MechanicID FROM web_user WHERE Login = ?',
    [login]
  );
  return rows[0];
}

module.exports = { checkConnection, findUser, pool };
