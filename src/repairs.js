const express = require('express');
const { pool } = require('./db');
const pages = require('./pages');

function requireValue(condition, message, status = 400) {
  if (!condition) throw Object.assign(new Error(message), { status });
}

function id(value) {
  requireValue(typeof value === 'string' && /^[1-9]\d{0,9}$/.test(value)
    && Number(value) <= 4294967295, 'Некоректний ідентифікатор.');
  return Number(value);
}

function date(value, earliest) {
  requireValue(typeof value === 'string' && /^[1-9]\d{3}-\d{2}-\d{2}$/.test(value),
    'Вкажіть дату у форматі РРРР-ММ-ДД.');
  const parsed = new Date(value + 'T00:00:00Z');
  requireValue(!Number.isNaN(parsed.getTime()) && parsed.toISOString().startsWith(value),
    'Такої календарної дати немає.');
  requireValue(value <= pages.today(), 'Дата події не може бути в майбутньому.');
  requireValue(!earliest || value >= earliest, 'Дата не може передувати ' + earliest + '.');
  return value;
}

function price(value) {
  requireValue(typeof value === 'string' && /^\d{1,8}([.,]\d{1,2})?$/.test(value),
    'Вкажіть ціну від 0,00 до 99 999 999,99 грн із точністю до копійок.');
  return value.replace(',', '.');
}

async function transaction(action) {
  const db = await pool.getConnection();
  try {
    await db.beginTransaction();
    const result = await action(db);
    await db.commit();
    return result;
  } catch (err) {
    await db.rollback();
    throw err;
  } finally {
    db.release();
  }
}

// Усі зміни одного ремонту спочатку блокують його рядок, потім дочірні роботи.
async function changeRepair(repairId, action) {
  return transaction(async db => {
    const [[repair]] = await db.execute(
      'SELECT StartDate, EndDate, Status FROM repair WHERE RepairID = ? FOR UPDATE', [repairId]);
    requireValue(repair, 'Ремонт не знайдено.', 404);
    requireValue(repair.Status !== 'Завершено' && !repair.EndDate,
      'Ремонт уже закрито. Зміни недоступні.', 409);
    return action(db, repair);
  });
}

const mechanicsSql = `SELECT m.MechanicID, CONCAT_WS(' ', m.LastName, m.FirstName, m.MiddleName) AS FullName
  FROM mechanic m JOIN web_user u ON u.MechanicID = m.MechanicID
  WHERE u.Role = 'mechanic' ORDER BY m.LastName, m.FirstName`;
const typesSql = 'SELECT WorkTypeID, Name, BasePrice, StandardDuration FROM worktype ORDER BY Name';
const partsSql = `SELECT p.SparePartID, p.Name, s.Name AS Supplier
  FROM sparepart p JOIN supplier s ON s.SupplierID = p.SupplierID ORDER BY p.Name, s.Name`;

async function active(req, res) {
  const term = typeof req.query.q === 'string' ? req.query.q.trim().slice(0, 100) : '';
  const [rows] = await pool.execute(`SELECT * FROM active_repairs_view
    WHERE LOCATE(?, CONCAT_WS(' ', RepairID, Brand, RegistrationNumber, ClientName, Status)) > 0
    ORDER BY StartDate DESC, RepairID DESC`, [term]);
  res.send(pages.active(rows, term));
}

async function intake(req, res) {
  const clientId = req.query.clientId ? id(req.query.clientId) : null;
  const carId = req.query.carId ? id(req.query.carId) : null;
  const [clients] = await pool.execute(`SELECT ClientID,
    CONCAT_WS(' ', LastName, FirstName, MiddleName) AS FullName FROM client ORDER BY LastName, FirstName`);
  const [cars] = await pool.execute(`SELECT CarID, Brand, RegistrationNumber, ManufactureYear
    FROM car WHERE ClientID = ? ORDER BY Brand, RegistrationNumber`, [clientId]);
  const car = cars.find(row => row.CarID === carId);
  requireValue(!carId || car, 'Автомобіль не належить вибраному клієнту.');
  let history = [];
  if (car) [[history]] = await pool.execute('CALL GetCarRepairHistory(?)', [carId]);
  res.send(pages.intake(clients, clientId, cars, car, history));
}

async function receive(req, res) {
  const { carId, clientId, date: received } = req.body;
  const [result] = await pool.execute(`INSERT INTO repair (CarID, StartDate)
    SELECT CarID, ? FROM car WHERE CarID = ? AND ClientID = ?`,
    [date(received), id(carId), id(clientId)]);
  requireValue(result.affectedRows === 1, 'Перевірте автомобіль і власника.');
  res.redirect(303, '/admin/repairs/' + result.insertId);
}

async function card(req, res) {
  const repairId = id(req.params.id);
  const data = await transaction(async db => {
    const [[repair]] = await db.execute(`SELECT r.*, c.Brand, c.RegistrationNumber, c.ManufactureYear,
      c.ClientID, CONCAT_WS(' ', cl.LastName, cl.FirstName, cl.MiddleName) AS ClientName
      FROM repair r JOIN car c ON c.CarID = r.CarID JOIN client cl ON cl.ClientID = c.ClientID
      WHERE r.RepairID = ?`, [repairId]);
    requireValue(repair, 'Ремонт не знайдено.', 404);
    const [[works]] = await db.execute('CALL GetRepairWorks(?)', [repairId]);
    const [[{ total }]] = await db.execute('SELECT GetRepairTotalCost(?) AS total', [repairId]);
    const [used] = await db.execute(`SELECT w.RepairWorkID, p.Name, s.Name AS Supplier
      FROM repairwork w JOIN repairworkpart x ON w.RepairWorkID = x.RepairWorkID
      JOIN sparepart p ON p.SparePartID = x.SparePartID JOIN supplier s ON s.SupplierID = p.SupplierID
      WHERE w.RepairID = ? ORDER BY p.Name, s.Name`, [repairId]);
    for (const work of works) work.parts = used.filter(p => p.RepairWorkID === work.RepairWorkID);
    return { repair, works, total };
  });
  if (!data.repair.EndDate && data.repair.Status !== 'Завершено') {
    [data.types] = await pool.execute(typesSql);
    [data.mechanics] = await pool.execute(mechanicsSql);
    [data.parts] = await pool.execute(partsSql);
  }
  res.send(pages.card(data));
}

async function assign(req, res) {
  const repairId = id(req.params.id);
  const { typeId, mechanicId, actualPrice, partId } = req.body;
  const type = id(typeId);
  const mechanic = id(mechanicId);
  const amount = price(actualPrice);
  const parts = (partId === undefined ? [] : [].concat(partId)).map(id);
  requireValue(new Set(parts).size === parts.length, 'Запчастини не повинні повторюватися.');
  await changeRepair(repairId, async db => {
    const [[eligible]] = await db.execute(
      "SELECT UserID FROM web_user WHERE MechanicID = ? AND Role = 'mechanic' FOR SHARE", [mechanic]);
    requireValue(eligible, 'Виберіть майстра з активним обліковим записом.');
    const [[kind]] = await db.execute('SELECT WorkTypeID FROM worktype WHERE WorkTypeID = ?', [type]);
    requireValue(kind, 'Вид роботи не знайдено.');
    const [result] = await db.execute(`INSERT INTO repairwork (RepairID, WorkTypeID, MechanicID, ActualPrice)
      VALUES (?, ?, ?, ?)`, [repairId, type, mechanic, amount]);
    for (const part of parts) {
      const [link] = await db.execute(`INSERT INTO repairworkpart (RepairWorkID, SparePartID)
        SELECT ?, SparePartID FROM sparepart WHERE SparePartID = ?`, [result.insertId, part]);
      requireValue(link.affectedRows === 1, 'Одна із запчастин недоступна.');
    }
  });
  res.redirect(303, '/admin/repairs/' + repairId);
}

async function start(req, res) {
  const repairId = id(req.params.id);
  const workId = id(req.params.workId);
  await changeRepair(repairId, async (db, repair) => {
    const started = date(req.body.date, repair.StartDate);
    const [result] = await db.execute(`UPDATE repairwork SET StartDate = ?
      WHERE RepairWorkID = ? AND RepairID = ? AND StartDate IS NULL AND EndDate IS NULL`,
      [started, workId, repairId]);
    requireValue(result.affectedRows === 1, 'Цю роботу неможливо розпочати.', 409);
    if (repair.Status === 'Прийнято') {
      await db.execute("UPDATE repair SET Status = 'У ремонті' WHERE RepairID = ?", [repairId]);
    }
  });
  res.redirect(303, '/admin/repairs/' + repairId);
}

async function close(req, res) {
  const repairId = id(req.params.id);
  await changeRepair(repairId, async (db, repair) => {
    const ended = date(req.body.date, repair.StartDate);
    const [works] = await db.execute('SELECT EndDate FROM repairwork WHERE RepairID = ? FOR UPDATE', [repairId]);
    requireValue(works.length || req.body.confirmEmpty === 'yes',
      'Підтвердьте закриття ремонту без робіт.', 409);
    requireValue(works.every(w => w.EndDate), 'Спочатку завершіть усі роботи.', 409);
    requireValue(works.every(w => w.EndDate <= ended),
      'Ремонт не можна закрити раніше, ніж завершено останню роботу.');
    await db.execute("UPDATE repair SET EndDate = ?, Status = 'Завершено' WHERE RepairID = ?", [ended, repairId]);
  });
  res.redirect(303, '/admin/repairs/' + repairId);
}

async function mine(req, res) {
  const { mechanicId } = req.session.user;
  const [works] = await pool.execute(`SELECT w.RepairWorkID, w.StartDate, w.EndDate, t.Name AS WorkName,
      r.RepairID, r.Status, r.StartDate AS Received, r.EndDate AS Closed,
      c.Brand, c.RegistrationNumber, c.ManufactureYear
    FROM repairwork w JOIN repair r ON r.RepairID = w.RepairID
    JOIN car c ON c.CarID = r.CarID JOIN worktype t ON t.WorkTypeID = w.WorkTypeID
    WHERE w.MechanicID = ?
    ORDER BY w.EndDate IS NULL DESC, w.StartDate IS NOT NULL DESC, w.RepairWorkID DESC`, [mechanicId]);
  const [types] = await pool.execute(typesSql);
  res.send(pages.mine(works, types, mechanicId));
}

async function finish(req, res) {
  const { mechanicId } = req.session.user;
  const workId = id(req.params.workId);
  const [[owned]] = await pool.execute(
    'SELECT RepairID FROM repairwork WHERE RepairWorkID = ? AND MechanicID = ?', [workId, mechanicId]);
  requireValue(owned, 'Робота недоступна.', 403);
  await changeRepair(owned.RepairID, async (db, repair) => {
    const [[work]] = await db.execute(`SELECT StartDate, EndDate FROM repairwork
      WHERE RepairWorkID = ? AND MechanicID = ? AND RepairID = ? FOR UPDATE`,
      [workId, mechanicId, owned.RepairID]);
    requireValue(work, 'Робота недоступна.', 403);
    requireValue(work.StartDate && !work.EndDate, 'Завершити можна лише розпочату роботу.', 409);
    requireValue(Object.keys(req.body).every(key => key === 'date'), 'Дозволено змінити лише дату завершення.');
    const ended = date(req.body.date, work.StartDate);
    requireValue(ended >= repair.StartDate, 'Дата передує прийманню авто.');
    await db.execute(`UPDATE repairwork SET EndDate = ?
      WHERE RepairWorkID = ? AND MechanicID = ? AND EndDate IS NULL`, [ended, workId, mechanicId]);
  });
  res.redirect(303, '/mechanic');
}

module.exports = function routes(requireRole) {
  const router = express.Router();
  router.use('/admin', requireRole('admin'));
  router.use('/mechanic', requireRole('mechanic'));
  router.post(['/admin/*path', '/mechanic/*path'], (req, res, next) => {
    if (!req.is('application/x-www-form-urlencoded')) return res.sendStatus(415);
    next();
  });
  router.get('/admin', active);
  router.get('/admin/intake', intake);
  router.post('/admin/repairs', receive);
  router.get('/admin/repairs/:id', card);
  router.post('/admin/repairs/:id/works', assign);
  router.post('/admin/repairs/:id/works/:workId/start', start);
  router.post('/admin/repairs/:id/close', close);
  router.get('/mechanic', mine);
  router.post('/mechanic/works/:workId/finish', finish);
  router.use((err, req, res, next) => {
    if (!err.status || err.status >= 500) return next(err);
    const back = req.session.user.role === 'mechanic' ? '/mechanic' : '/admin';
    res.status(err.status).send(pages.error(err.message, back));
  });
  return router;
};
