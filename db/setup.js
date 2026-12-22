// One-time local installation. Only the PowerShell launcher passes the admin password.
const fs = require('node:fs');
const path = require('node:path');
const { randomBytes } = require('node:crypto');
const mysql = require('mysql2/promise');
const { hashPassword } = require('../src/password');

const root = path.resolve(__dirname, '..');
const envFile = path.join(root, '.env');
const accountsFile = path.join(root, 'secrets', 'accounts.json');
const token = size => randomBytes(size).toString('base64url');
const database = 'auto_workshop_web';

function readScripts() {
  return ['schema.sql', 'seed.sql', 'objects.sql'].map(file => {
    const sql = fs.readFileSync(path.join(__dirname, file), 'utf8');
    if (/\b(USE|DEFINER|DROP|TRUNCATE|GRANT)\b|auto_workshop\w*[`"]?\s*\./i.test(sql.replace(/^--.*$/gm, ''))) {
      throw new Error('Перевірте схему та посилання у ' + file);
    }
    return sql;
  });
}

async function createUsers(db) {
  const [mechanics] = await db.execute('SELECT MechanicID FROM mechanic ORDER BY MechanicID LIMIT 2');
  if (mechanics.length !== 2) throw new Error('Недостатньо майстрів.');
  const accounts = [null, ...mechanics.map(row => row.MechanicID)].map(mechanicId => ({
    role: mechanicId === null ? 'admin' : 'mechanic',
    mechanicId,
    login: (mechanicId === null ? 'admin' : 'mechanic' + mechanicId) + '-' + token(4),
    password: token(15)
  }));

  await db.beginTransaction();
  try {
    for (const user of accounts) {
      await db.execute(
        'INSERT INTO web_user (Login, PasswordHash, Role, MechanicID) VALUES (?, ?, ?, ?)',
        [user.login, await hashPassword(user.password), user.role, user.mechanicId]
      );
    }
    fs.writeFileSync(accountsFile, JSON.stringify(accounts, null, 2) + '\n', { flag: 'wx', mode: 0o600 });
    await db.commit();
  } catch (err) {
    await db.rollback();
    throw err;
  }
}

async function setup() {
  const args = process.argv.slice(2);
  const checkOnly = args.length === 1 && args[0] === '--check';
  if (args.length && !checkOnly) throw new Error('Невідомі параметри запуску.');
  if (process.stdin.isTTY) throw new Error('Запустіть db/setup.ps1 у PowerShell.');
  const scripts = readScripts();
  const serverPublicKey = fs.readFileSync(path.join(root, 'secrets', 'mysql-public.pem'), 'utf8');
  const password = fs.readFileSync(0, 'utf8').replace(/\r?\n$/, '');
  if (!password) throw new Error('Порожній пароль адміністратора.');
  const db = await mysql.createConnection({
    host: '127.0.0.1', port: 3306, user: 'root', password,
    serverPublicKey, charset: 'utf8mb4', multipleStatements: !checkOnly
  });
  try {
    const [[{ schema_count: schemas }]] = await db.execute(
      'SELECT COUNT(*) AS schema_count FROM information_schema.SCHEMATA WHERE SCHEMA_NAME = ?', [database]
    );
    const [[{ accounts }]] = await db.execute(
      'SELECT COUNT(*) AS accounts FROM mysql.user WHERE User = ?', ['aw_web']
    );
    console.log('auto_workshop_web:', schemas ? 'існує' : 'відсутня');
    console.log('aw_web:', accounts ? 'існує' : 'відсутній');
    if (schemas) {
      const [tables] = await db.execute(
        'SELECT TABLE_NAME, TABLE_TYPE FROM information_schema.TABLES WHERE TABLE_SCHEMA = ? ORDER BY TABLE_NAME',
        [database]
      );
      console.log('Таблиці та подання:', tables.length);
      for (const table of tables) console.log(table.TABLE_TYPE, table.TABLE_NAME);
    }
    if (checkOnly) return;
    if (schemas || accounts) throw new Error('Схема або акаунт уже існує. Змін не внесено.');
    if (fs.existsSync(envFile) || fs.existsSync(accountsFile)) {
      throw new Error('Локальні файли вже існують. Перезапис заборонено.');
    }

    fs.mkdirSync(path.dirname(accountsFile), { recursive: true });
    await db.query('CREATE DATABASE auto_workshop_web CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci');
    await db.query('USE auto_workshop_web');
    const [[{ current }]] = await db.query('SELECT DATABASE() AS current');
    if (current !== database) throw new Error('Неправильна цільова схема.');
    // Only trusted SQL files are submitted as batches, including compound routine bodies.
    for (const sql of scripts) await db.query(sql);

    await createUsers(db);
    const appPassword = token(32) + 'aA1!';
    const config = [
      'PORT=3000', 'DB_HOST=127.0.0.1', 'DB_PORT=3306', 'DB_NAME=' + database,
      'DB_USER=aw_web', 'DB_PASSWORD=' + appPassword, 'SESSION_SECRET=' + token(48)
    ];
    fs.writeFileSync(envFile, config.join('\n') + '\n', { flag: 'wx', mode: 0o600 });
    await db.query("CREATE USER 'aw_web'@'localhost' IDENTIFIED BY ?", [appPassword]);
    await db.query("GRANT SELECT ON auto_workshop_web.web_user TO 'aw_web'@'localhost'");
    console.log('Вебкопію, aw_web і три вебобліковки створено.');
  } finally {
    await db.end();
  }
}

setup().catch(err => {
  console.error('Налаштування зупинено.', err.code || err.message);
  process.exitCode = 1;
});
