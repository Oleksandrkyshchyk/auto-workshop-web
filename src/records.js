const express = require('express');
const { pool } = require('./db');
const { requireValue, id, price } = require('./validation');
const pages = require('./pages');

const records = express.Router();
const typesSql = 'SELECT WorkTypeID, Name, BasePrice, StandardDuration FROM worktype ORDER BY Name';
const suppliersSql = 'SELECT SupplierID, Name, Phone FROM supplier ORDER BY Name, SupplierID';
const catalogs = {
  types: { key: 'WorkTypeID', sql: typesSql },
  mechanics: { key: 'MechanicID', sql: 'SELECT MechanicID, LastName, FirstName, MiddleName FROM mechanic ORDER BY LastName, FirstName' },
  parts: { key: 'SparePartID', sql: `SELECT p.SparePartID, p.Name, p.SupplierID, s.Name AS Supplier
    FROM sparepart p JOIN supplier s ON s.SupplierID = p.SupplierID` },
  suppliers: { key: 'SupplierID', sql: suppliersSql }
};

function text(value, max, optional = false) {
  if (optional && value === undefined) return null;
  requireValue(typeof value === 'string', 'Перевірте поля форми.');
  const trimmed = value.trim();
  requireValue(optional || trimmed, 'Заповніть обов’язкові поля.');
  requireValue([...trimmed].length <= max && !/[\x00-\x1f]/.test(trimmed),
    `Перевірте текст поля. Максимальна довжина — ${max} символів.`);
  return trimmed || null;
}

function searchTerm(query) {
  return text(query.q, 152, true) || '';
}

async function listPage(sql, params, orderBy, requested = '1') {
  const size = 20;
  const number = id(requested);
  const [[{ total }]] = await pool.execute(`SELECT COUNT(*) AS total FROM (${sql}) AS matches`, params);
  const last = Math.max(1, Math.ceil(total / size));
  const current = Math.min(number, last);
  const [rows] = await pool.execute(`${sql} ORDER BY ${orderBy} LIMIT ? OFFSET ?`,
    [...params, size, (current - 1) * size]);
  return { rows, total, current, last };
}

function phone(value) {
  const number = text(value, 20);
  requireValue(/^\+?[\d ()-]+$/.test(number) && /\d/.test(number), 'Перевірте номер телефону.');
  return number;
}

function person(body) {
  return [text(body.lastName, 50), text(body.firstName, 50), text(body.middleName, 50, true)];
}

function fields(body, allowed) {
  requireValue(body && Object.keys(body).every(key => allowed.includes(key)), 'Недозволене поле форми.');
}

async function save(recordId, insert, update, values) {
  if (!recordId) {
    const [result] = await pool.execute(insert, values);
    return result.insertId;
  }
  const [result] = await pool.execute(update, [...values, recordId]);
  requireValue(result.affectedRows, 'Запис не знайдено.', 404);
  return recordId;
}

records.get('/intake', async (req, res) => {
  const { clientId, carId, form } = req.query;
  const term = searchTerm(req.query);
  if (!clientId) {
    requireValue(!carId && (!form || form === 'client'), 'Спочатку виберіть клієнта.');
    const result = await listPage(`SELECT c.ClientID, c.Phone,
      CONCAT_WS(' ', c.LastName, c.FirstName, c.MiddleName) AS FullName,
      a.CarID, a.Brand, a.RegistrationNumber
      FROM client c LEFT JOIN car a ON a.ClientID = c.ClientID
      WHERE LOCATE(?, CONCAT_WS(' ', c.LastName, c.FirstName, c.MiddleName)) > 0
         OR LOCATE(?, a.RegistrationNumber) > 0`, [term, term],
      'c.LastName, c.FirstName, c.ClientID, a.Brand, a.CarID', req.query.page);
    return res.send(pages.clients(result, term, form));
  }
  const owner = id(clientId);
  const [[client]] = await pool.execute(`SELECT ClientID, LastName, FirstName, MiddleName, Address, Phone
    FROM client WHERE ClientID = ?`, [owner]);
  requireValue(client, 'Клієнта не знайдено.', 404);
  const [cars] = await pool.execute(`SELECT CarID, Brand, RegistrationNumber, ManufactureYear
    FROM car WHERE ClientID = ? ORDER BY Brand, RegistrationNumber`, [owner]);
  const selected = carId ? id(carId) : null;
  const car = cars.find(row => row.CarID === selected);
  requireValue(!selected || car, 'Автомобіль не належить вибраному клієнту.');
  requireValue(!form || form === 'client' || form === 'car', 'Невідома форма.');
  let history = [];
  if (car) [[history]] = await pool.execute('CALL GetCarRepairHistory(?)', [selected]);
  res.send(pages.intake(client, cars, car, history, form));
});

records.post(['/clients', '/clients/:id'], async (req, res) => {
  const b = req.body;
  fields(b, ['lastName', 'firstName', 'middleName', 'address', 'phone']);
  const clientId = await save(req.params.id && id(req.params.id),
    'INSERT INTO client (LastName, FirstName, MiddleName, Address, Phone) VALUES (?, ?, ?, ?, ?)',
    'UPDATE client SET LastName = ?, FirstName = ?, MiddleName = ?, Address = ?, Phone = ? WHERE ClientID = ?',
    [...person(b), text(b.address, 255), phone(b.phone)]);
  res.redirect(303, '/admin/intake?clientId=' + clientId);
});

records.post(['/clients/:owner/cars', '/cars/:id'], async (req, res) => {
  const b = req.body;
  fields(b, ['brand', 'registrationNumber', 'year']);
  const current = new Date().getFullYear();
  requireValue(typeof b.year === 'string' && /^\d{4}$/.test(b.year) && b.year >= 1886 && b.year <= current,
    `Рік випуску має бути від 1886 до ${current}.`);
  const values = [text(b.brand, 50), text(b.registrationNumber, 20), Number(b.year)];
  const carId = req.params.id && id(req.params.id);
  let owner;
  if (carId) {
    const [[car]] = await pool.execute('SELECT ClientID FROM car WHERE CarID = ?', [carId]);
    requireValue(car, 'Автомобіль не знайдено.', 404);
    owner = car.ClientID;
  } else {
    owner = id(req.params.owner);
    const [[client]] = await pool.execute('SELECT ClientID FROM client WHERE ClientID = ?', [owner]);
    requireValue(client, 'Власника не знайдено.');
    values.push(owner);
  }
  const [[duplicate]] = await pool.execute(
    'SELECT CarID FROM car WHERE RegistrationNumber = ?', [values[1]]);
  requireValue(!duplicate || duplicate.CarID === carId, 'Цей реєстраційний номер уже зайнятий.', 409);
  const saved = await save(carId,
    'INSERT INTO car (Brand, RegistrationNumber, ManufactureYear, ClientID) VALUES (?, ?, ?, ?)',
    'UPDATE car SET Brand = ?, RegistrationNumber = ?, ManufactureYear = ? WHERE CarID = ?', values);
  res.redirect(303, `/admin/intake?clientId=${owner}&carId=${saved}`);
});

records.get('/catalog', async (req, res) => {
  const { tab = 'types', edit } = req.query;
  requireValue(typeof tab === 'string' && Object.hasOwn(catalogs, tab), 'Невідома вкладка.', 404);
  const { sql, key } = catalogs[tab];
  const term = tab === 'parts' ? searchTerm(req.query) : '';
  let rows, result;
  if (tab === 'parts') {
    result = await listPage(`${sql} WHERE LOCATE(?, p.Name) > 0 OR LOCATE(?, s.Name) > 0`,
      [term, term], 'p.Name, s.Name, p.SparePartID', req.query.page);
    rows = result.rows;
  } else {
    [rows] = await pool.execute(sql);
  }
  let record;
  if (edit === 'new') {
    requireValue(tab !== 'mechanics', 'Додавання майстрів недоступне.', 403);
    record = {};
  } else if (edit !== undefined) {
    const recordId = id(edit);
    if (tab === 'parts') {
      [[record]] = await pool.execute(`${sql} WHERE p.SparePartID = ?`, [recordId]);
    } else {
      record = rows.find(row => row[key] === recordId);
    }
    requireValue(record, 'Запис не знайдено.', 404);
  }
  const [suppliers] = tab === 'parts' && record ? await pool.execute(suppliersSql) : [[]];
  res.send(pages.catalog(tab, key, rows, record, suppliers, result, term));
});

records.post(['/catalog/:tab', '/catalog/:tab/:id'], async (req, res) => {
  const b = req.body;
  const tab = req.params.tab;
  const recordId = req.params.id && id(req.params.id);
  switch (tab) {
    case 'types': {
      fields(b, ['name', 'basePrice', 'duration']);
      requireValue(typeof b.duration === 'string' && /^\d{1,4}([.,]\d{1,2})?$/.test(b.duration)
        && /[1-9]/.test(b.duration), 'Вкажіть тривалість від 0,01 до 9999,99 год.');
      await save(recordId,
        'INSERT INTO worktype (Name, BasePrice, StandardDuration) VALUES (?, ?, ?)',
        'UPDATE worktype SET Name = ?, BasePrice = ?, StandardDuration = ? WHERE WorkTypeID = ?',
        [text(b.name, 100), price(b.basePrice), b.duration.replace(',', '.')]);
      break;
    }
    case 'mechanics':
      requireValue(recordId, 'Додавання майстрів недоступне.', 403);
      fields(b, ['lastName', 'firstName', 'middleName']);
      await save(recordId, null,
        'UPDATE mechanic SET LastName = ?, FirstName = ?, MiddleName = ? WHERE MechanicID = ?', person(b));
      break;
    case 'parts': {
      fields(b, ['name', 'supplierId']);
      const supplierId = id(b.supplierId);
      const [[supplier]] = await pool.execute('SELECT SupplierID FROM supplier WHERE SupplierID = ?', [supplierId]);
      requireValue(supplier, 'Виберіть наявного постачальника.');
      await save(recordId,
        'INSERT INTO sparepart (Name, SupplierID) VALUES (?, ?)',
        'UPDATE sparepart SET Name = ?, SupplierID = ? WHERE SparePartID = ?', [text(b.name, 100), supplierId]);
      break;
    }
    case 'suppliers':
      fields(b, ['name', 'phone']);
      await save(recordId,
        'INSERT INTO supplier (Name, Phone) VALUES (?, ?)',
        'UPDATE supplier SET Name = ?, Phone = ? WHERE SupplierID = ?', [text(b.name, 100), phone(b.phone)]);
      break;
    default:
      requireValue(false, 'Невідома вкладка.', 404);
  }
  res.redirect(303, '/admin/catalog?tab=' + tab);
});

records.use((err, req, res, next) => {
  if (err.code === 'ER_DUP_ENTRY') {
    return res.status(409).send(pages.error('Цей реєстраційний номер уже зайнятий.', '/admin/intake'));
  }
  if (!err.status || err.status >= 500) return next(err);
  const [, section, tab] = req.path.split('/');
  let back = '/admin/intake';
  if (section === 'catalog') back = '/admin/catalog' + (Object.hasOwn(catalogs, tab) ? '?tab=' + tab : '');
  res.status(err.status).send(pages.error(err.message, back));
});

module.exports = { records, typesSql, listPage, searchTerm };
