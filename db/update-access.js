const fs = require('node:fs');
const path = require('node:path');
const mysql = require('mysql2/promise');
const { hashPassword } = require('../src/password');

const local = file => path.join(__dirname, '..', 'secrets', file);

async function update() {
  if (process.stdin.isTTY) throw new Error('Запустіть db/update-access.ps1.');
  const password = fs.readFileSync(0, 'utf8').replace(/\r?\n$/, '');
  if (!password) throw new Error('Порожній пароль адміністратора.');
  const input = local('demo-input.json');
  const data = fs.readFileSync(input, 'utf8').replace(/^\uFEFF/, '');
  let accounts;
  try {
    accounts = JSON.parse(data);
  } catch {
    throw new Error('Перевірте формат secrets/demo-input.json.');
  }
  const grants = fs.readFileSync(path.join(__dirname, 'catalog-grants.sql'), 'utf8');
  const db = await mysql.createConnection({
    host: '127.0.0.1', port: 3306, database: 'auto_workshop_web', user: 'root', password,
    serverPublicKey: fs.readFileSync(local('mysql-public.pem'), 'utf8'), charset: 'utf8mb4'
  });
  try {
    const [staff] = await db.execute('SELECT MechanicID FROM mechanic ORDER BY MechanicID');
    const ids = [null, ...staff.map(m => m.MechanicID)];
    if (!Array.isArray(accounts) || staff.length !== 5 || accounts.length !== ids.length ||
        !ids.every(id => accounts.some(a => a?.mechanicId === id &&
          a.role === (id === null ? 'admin' : 'mechanic') &&
          typeof a.login === 'string' && a.login && a.login === a.login.trim() && a.login.length <= 64 &&
          typeof a.password === 'string' && a.password.length && a.password.length <= 256))) {
      throw new Error('Перевірте склад локальних облікових записів.');
    }

    // GRANT завершує поточну транзакцію, тому права надаємо до зміни обліковок.
    for (const sql of grants.split(';').map(s => s.trim()).filter(Boolean)) await db.query(sql);
    await db.beginTransaction();
    try {
      const [existing] = await db.execute('SELECT UserID, Role, MechanicID FROM web_user FOR UPDATE');
      if (existing.filter(row => row.Role === 'admin').length !== 1) {
        throw new Error('Очікується один адміністратор.');
      }
      for (const user of accounts) {
        const current = existing.find(r => r.Role === user.role && r.MechanicID === user.mechanicId);
        const hash = await hashPassword(user.password);
        if (current) {
          await db.execute('UPDATE web_user SET Login = ?, PasswordHash = ? WHERE UserID = ?',
            [user.login, hash, current.UserID]);
        } else {
          await db.execute('INSERT INTO web_user (Login, PasswordHash, Role, MechanicID) VALUES (?, ?, ?, ?)',
            [user.login, hash, user.role, user.mechanicId]);
        }
      }
      await db.commit();
    } catch (err) {
      await db.rollback();
      throw err;
    }
    fs.renameSync(input, local('accounts.json'));
    console.log('Права та шість облікових записів оновлено.');
  } finally {
    await db.end();
  }
}

update().catch(err => {
  console.error('Оновлення зупинено.', err.code || err.message);
  process.exitCode = 1;
});
