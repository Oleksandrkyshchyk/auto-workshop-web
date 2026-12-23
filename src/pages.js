const { readFileSync } = require('node:fs');
const path = require('node:path');
const layout = readFileSync(path.join(__dirname, '..', 'public', 'home.html'), 'utf8');

function h(value) {
  return String(value).replaceAll('&', '&amp;').replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;').replaceAll('"', '&quot;').replaceAll("'", '&#39;');
}

function today() {
  const now = new Date();
  return [now.getFullYear(), now.getMonth() + 1, now.getDate()].map(v => String(v).padStart(2, '0')).join('-');
}

function money(amount) {
  const [whole, cents] = String(amount).split('.');
  return whole.replace(/\B(?=(\d{3})+(?!\d))/g, ' ') + ',' + cents + ' грн';
}

function day(value) {
  return value ? `<time datetime="${value}">${value.split('-').reverse().join('.')}</time>` : '—';
}

function dateField(label, min) {
  const current = today();
  return `<label>${label}<input type="date" name="date" value="${current}" max="${current}"
    ${min ? `min="${min}"` : ''} required></label>`;
}

function status(value) {
  const color = ['У ремонті', 'У роботі'].includes(value) ? 'blue'
    : ['Завершено', 'Виконано'].includes(value) ? 'green' : 'amber';
  return `<span class="badge ${color}">${h(value)}</span>`;
}

function workState(w) {
  return status(w.EndDate ? 'Виконано' : w.StartDate ? 'У роботі' : 'Призначено');
}

function vehicle(c) {
  return `<strong>${h(c.Brand)}</strong> <span class="plate">${h(c.RegistrationNumber)}</span>`;
}

function page(title, content, tab = 'repairs', mechanicId) {
  const links = mechanicId ? [['mine', '/mechanic', 'Мої роботи']] :
    [['repairs', '/admin', 'Ремонти'], ['intake', '/admin/intake', 'Клієнти й автомобілі'],
      ['catalog', '/admin/catalog', 'Довідники']];
  const nav = links.map(([key, url, label]) =>
    `<a href="${url}" ${key === tab ? 'aria-current="page"' : ''}>${label}</a>`).join('');
  const role = mechanicId ? 'Майстер №' + mechanicId : 'Адміністратор';
  const values = { title: h(title), content, role, nav };
  return layout.replace(/{{(\w+)}}/g, (_, key) => values[key]);
}

function table(headings, rows, empty) {
  if (!rows.length) return `<p class="empty">${empty}</p>`;
  return `<div class="scroll"><table>
    <thead><tr>${headings.map(label => `<th scope="col">${label}</th>`).join('')}</tr></thead>
    <tbody>${rows.map(cells => `<tr>${cells.map((value, i) =>
      `<td data-label="${headings[i]}">${value}</td>`).join('')}</tr>`).join('')}</tbody>
  </table></div>`;
}

function listUrl(path, filters, number) {
  const params = new URLSearchParams();
  for (const [name, value] of Object.entries(filters)) {
    if (value) params.set(name, value);
  }
  if (number > 1) params.set('page', number);
  return params.size ? path + '?' + h(params.toString()) : path;
}

function pagination({ current, last, total }, path, filters) {
  const numbers = [1, current - 1, current, current + 1, last];
  const links = [];
  let previous = 0;
  for (const n of numbers) {
    if (n <= previous || n > last) continue;
    if (n > previous + 1) links.push('<span>…</span>');
    links.push(n === current ? `<strong aria-current="page">${n}</strong>` :
      `<a href="${listUrl(path, filters, n)}" aria-label="Сторінка ${n}">${n}</a>`);
    previous = n;
  }
  return `<div class="pager">
    <span>Знайдено: ${total} · Сторінка ${current} з ${last}</span>
    ${last > 1 ? `<div class="page-links">${links.join('')}</div>` : ''}
  </div>`;
}

function openRepair(row) {
  return `<a href="/admin/repairs/${row.RepairID}" aria-label="Відкрити ремонт №${row.RepairID}">Відкрити →</a>`;
}

function active(rows, term) {
  const list = table(['Ремонт', 'Автомобіль', 'Клієнт', 'Прийнято', 'Стан', 'Картка'],
    rows.map(r => [`<strong>№${r.RepairID}</strong>`, vehicle(r), h(r.ClientName),
      day(r.StartDate), status(r.Status), openRepair(r)]),
    term ? 'Збігів не знайдено. Змініть запит або очистьте пошук.' : 'Активних ремонтів немає.');
  return page('Активні ремонти', `
    <div class="heading"><h1>Активні ремонти <span class="count">${rows.length}</span></h1>
      <a class="button" href="/admin/intake">+ Прийняти авто</a></div>
    <section>
      <form class="search pad" method="get" action="/admin">
        <input name="q" type="search" aria-label="Пошук ремонтів" placeholder="№ ремонту, марка, номер авто або клієнт"
          maxlength="100" value="${h(term)}">
        <button class="outline">Знайти</button>${term ? '<a href="/admin">Очистити</a>' : ''}
      </form>${list}
    </section>`);
}

function input(label, name, value, max, attrs = '', required = true) {
  return `<label>${label}<input name="${name}" value="${h(value ?? '')}" maxlength="${max}"
    ${attrs} ${required ? 'required' : ''}></label>`;
}

function editor(title, action, fields, cancel) {
  return `<section class="pad stack"><h2>${title}</h2>
    <form method="post" action="${action}">
      <div class="fields edit">${fields}</div>
      <div class="action"><button>Зберегти</button><a class="outline" href="${cancel}">Скасувати</a></div>
    </form></section>`;
}

function personFields(row) {
  return input('Прізвище', 'lastName', row.LastName, 50)
    + input('Ім’я', 'firstName', row.FirstName, 50)
    + input('По батькові (за наявності)', 'middleName', row.MiddleName, 50, '', false);
}

function fullName(row) {
  return h([row.LastName, row.FirstName, row.MiddleName].filter(Boolean).join(' '));
}

function clientForm(client = {}) {
  const id = client.ClientID;
  return editor(id ? 'Редагування клієнта' : 'Новий клієнт', '/admin/clients' + (id ? '/' + id : ''),
    personFields(client) + input('Телефон', 'phone', client.Phone, 20, 'type="tel"')
      + input('Адреса', 'address', client.Address, 255),
    id ? '/admin/intake?clientId=' + id : '/admin/intake');
}

function clients(result, term, form) {
  const { rows } = result;
  const list = table(['Клієнт', 'Телефон', 'Автомобіль', 'Дії'], rows.map(c => {
    const link = '/admin/intake?clientId=' + c.ClientID;
    return [`<a class="name" href="${link}">${h(c.FullName)}</a><small>Клієнт №${c.ClientID}</small>`,
      h(c.Phone), c.CarID ? vehicle(c) : '—',
      c.CarID ? `<a href="${link}&amp;carId=${c.CarID}">Вибрати авто →</a>` :
        `<a href="${link}&amp;form=car">Додати авто →</a>`];
  }), 'Клієнтів і автомобілів не знайдено.');
  return page('Клієнти й автомобілі', `
    <div class="heading"><h1>Клієнти й автомобілі</h1>
      ${form ? '' : '<a class="button" href="/admin/intake?form=client">+ Додати клієнта</a>'}</div>
    ${form ? clientForm() : ''}
    <section><form class="search pad" method="get" action="/admin/intake">
      <input name="q" type="search" aria-label="Пошук клієнтів і авто" placeholder="ПІБ або реєстраційний номер"
        maxlength="152" value="${h(term)}">
      <button class="outline">Знайти</button>${term ? '<a href="/admin/intake">Очистити</a>' : ''}
    </form>${list}${pagination(result, '/admin/intake', { q: term })}</section>`, 'intake');
}

function intake(client, cars, car, history, form) {
  const clientId = client.ClientID;
  const url = '/admin/intake?clientId=' + clientId;
  const carUrl = id => url + '&amp;carId=' + id;
  const contacts = `<section class="pad contacts">
    <div class="heading"><h2>Контакти</h2><a href="${url}&amp;form=client">Редагувати</a></div>
    <dl>
      <dt>Телефон</dt><dd>${h(client.Phone)}</dd>
      <dt>Адреса</dt><dd>${h(client.Address)}</dd>
    </dl></section>`;
  const addCar = form === 'car' && !car ? '' :
    `<a class="button" href="${url}&amp;form=car">+ Додати авто</a>`;
  const fleet = table(['Автомобіль', 'Рік', 'Дані', 'Приймання та історія'], cars.map(c => [
    vehicle(c), c.ManufactureYear, `<a href="${carUrl(c.CarID)}&amp;form=car">Редагувати</a>`,
    c === car && !form ? '<span class="badge blue">Вибрано</span>' :
      `<a href="${carUrl(c.CarID)}#history">Вибрати →</a>`
  ]), 'У клієнта ще немає зареєстрованих авто.');
  let content = '';
  if (form === 'client') content = clientForm(client);
  else if (form === 'car') {
    content = editor(car ? 'Редагування авто' : 'Нове авто',
      car ? '/admin/cars/' + car.CarID : '/admin/clients/' + clientId + '/cars',
      input('Марка', 'brand', car?.Brand, 50)
        + input('Реєстраційний номер', 'registrationNumber', car?.RegistrationNumber, 20)
        + input('Рік випуску', 'year', car?.ManufactureYear, 4,
          `type="number" min="1886" max="${new Date().getFullYear()}"`),
      car ? carUrl(car.CarID) : url);
  } else if (car) {
    const list = table(['Ремонт', 'Прийнято', 'Закрито', 'Стан', 'Картка'],
      history.slice().reverse().map(r => ['№' + r.RepairID, day(r.StartDate), day(r.EndDate),
        status(r.Status), openRepair(r)]), 'Цей автомобіль ще не має звернень.');
    content = `<div class="split" id="history">
      <section class="pad stack"><div><h2>Приймання авто</h2><p>${vehicle(car)}</p></div>
        <form class="receive" method="post" action="/admin/repairs">
          <input type="hidden" name="clientId" value="${clientId}">
          <input type="hidden" name="carId" value="${car.CarID}">
          ${dateField('Дата приймання')}<button>Зареєструвати ремонт</button>
        </form></section>
      <section><div class="heading pad"><h2>Історія ремонтів</h2>
        <span class="plate">${h(car.RegistrationNumber)}</span></div>${list}</section>
    </div>`;
  }
  return page('Клієнти й автомобілі', `<a class="back" href="/admin/intake">← Усі клієнти й автомобілі</a>
    <div class="heading client-title"><h1>${fullName(client)}</h1><span>Клієнт №${clientId}</span></div>
    ${form ? content : ''}
    <div class="split">${contacts}
      <section><div class="heading pad"><h2>Автомобілі клієнта</h2>${addCar}</div>${fleet}</section>
    </div>
    ${form ? '' : content}`, 'intake');
}

const tabs = {
  types: 'Види робіт', mechanics: 'Майстри', parts: 'Запчастини', suppliers: 'Постачальники'
};

function catalogFields(tab, row, suppliers) {
  if (tab === 'mechanics') return personFields(row);
  const name = input('Назва', 'name', row.Name, 100);
  if (tab === 'suppliers') return name + input('Телефон', 'phone', row.Phone, 20, 'type="tel"');
  if (tab === 'parts') {
    return name + `<label>Постачальник<select name="supplierId" required>
      <option value="">Виберіть постачальника</option>
      ${suppliers.map(s => `<option value="${s.SupplierID}" ${s.SupplierID === row.SupplierID ? 'selected' : ''}>
        ${h(s.Name)} · ${h(s.Phone)}</option>`).join('')}</select></label>`;
  }
  return name + input('Базова ціна, грн', 'basePrice', row.BasePrice?.replace('.', ','), 11,
    'inputmode="decimal" pattern="[0-9]{1,8}([.,][0-9]{1,2})?"')
    + input('Нормативна тривалість, год', 'duration', row.StandardDuration?.replace('.', ','), 7,
      'inputmode="decimal" pattern="[0-9]{1,4}([.,][0-9]{1,2})?"');
}

function catalog(tab, key, rows, record, suppliers, result, term) {
  const url = listUrl('/admin/catalog', { tab, q: term }, result?.current);
  const nav = Object.entries(tabs).map(([name, label]) =>
    `<a href="/admin/catalog?tab=${name}" ${tab === name ? 'aria-current="page"' : ''}>${label}</a>`).join('');
  const columns = {
    types: ['Назва', 'Базова ціна', 'Норма, год'],
    mechanics: ['№', 'ПІБ'],
    parts: ['Назва', 'Постачальник'],
    suppliers: ['Назва', 'Телефон']
  };
  const list = table([...columns[tab], 'Дії'], rows.map(r => {
    const cells = tab === 'mechanics' ? [r.MechanicID, fullName(r)] : [h(r.Name)];
    if (tab === 'types') cells.push(money(r.BasePrice), r.StandardDuration.replace('.', ','));
    if (tab === 'parts') cells.push(h(r.Supplier));
    if (tab === 'suppliers') cells.push(h(r.Phone));
    return [...cells, `<a href="${url}&amp;edit=${r[key]}">Редагувати</a>`];
  }), term ? 'Запчастин не знайдено.' : 'Записів ще немає.');
  const search = tab === 'parts' ? `<form class="search pad" method="get" action="/admin/catalog">
    <input type="hidden" name="tab" value="parts">
    <input name="q" type="search" aria-label="Пошук запчастин" placeholder="Назва запчастини або постачальник"
      maxlength="152" value="${h(term)}">
    <button class="outline">Знайти</button>${term ? '<a href="/admin/catalog?tab=parts">Очистити</a>' : ''}
  </form>` : '';
  const add = tab !== 'mechanics' && !record ? `<a class="button" href="${url}&amp;edit=new">+ Додати</a>` : '';
  const form = record ? editor(record[key] ? 'Редагування запису' : 'Новий запис',
    '/admin/catalog/' + tab + (record[key] ? '/' + record[key] : ''),
    catalogFields(tab, record, suppliers), url) : '';
  return page('Довідники', `<h1>Довідники</h1>
    <nav class="tabs" aria-label="Довідники">${nav}</nav>${form}
    <section><div class="heading pad"><h2>${tabs[tab]} <span class="count">${result?.total ?? rows.length}</span></h2>
      ${add}</div>${search}${list}${result ? pagination(result, '/admin/catalog', { tab, q: term }) : ''}</section>`, 'catalog');
}

function actionDate(action, min, label) {
  return `<form class="action" method="post" action="${action}">
    ${dateField(label === 'Розпочати' ? 'Дата початку' : 'Дата завершення', min)}
    <button>${label}</button></form>`;
}

function assignment(url, types, mechanics, parts) {
  return `<details class="panel" id="assign"><summary>Призначити роботу</summary>
    <form method="post" action="${url}/works" class="pad stack">
      <div class="fields">
        <div class="type-picker">
          <label for="typeId">Вид роботи</label>
          <input type="search" id="type-search" aria-label="Пошук виду роботи" placeholder="Пошук за назвою" autocomplete="off">
          <select id="typeId" name="typeId" required>
            <option value="" disabled selected>Виберіть роботу</option>
            ${types.map(t => `<option value="${t.WorkTypeID}" data-base="${t.BasePrice}" data-hours="${t.StandardDuration}">${h(t.Name)} · ${money(t.BasePrice)}</option>`).join('')}
          </select><small id="base-price" aria-live="polite"></small>
        </div>
        <label>Майстер<select name="mechanicId" required>
          <option value="" disabled selected>Виберіть майстра</option>
          ${mechanics.map(m => `<option value="${m.MechanicID}">${h(m.FullName)}</option>`).join('')}
        </select></label>
        <label>Фактична ціна, грн
          <input name="actualPrice" type="text" inputmode="decimal" placeholder="0,00"
            maxlength="11" pattern="[0-9]{1,8}([.,][0-9]{1,2})?" required>
        </label>
      </div>
      <fieldset><legend>Запчастини <small>за потреби</small></legend>
        <div class="part-tools">
          <input type="search" id="part-search" aria-label="Пошук запчастин"
            placeholder="Назва запчастини або постачальник" autocomplete="off">
          <div class="part-pages">
            <button type="button" class="outline" id="part-prev" aria-label="Попередні запчастини">←</button>
            <span id="part-count" aria-live="polite"></span>
            <button type="button" class="outline" id="part-next" aria-label="Наступні запчастини">→</button>
          </div>
        </div>
        <div id="chosen-parts" hidden></div>
        <div class="parts">${parts.map(p => `<label class="choice">
          <input type="checkbox" name="partId" value="${p.SparePartID}">
          <span>${h(p.Name)}<small>${h(p.Supplier)}</small></span></label>`).join('')}</div>
      </fieldset>
      <button>Зберегти призначення</button>
    </form>
  </details>`;
}

function card({ repair: r, works, total, types, mechanics, parts }) {
  const url = '/admin/repairs/' + r.RepairID;
  const history = `/admin/intake?clientId=${r.ClientID}&amp;carId=${r.CarID}`;
  const closed = r.Status === 'Завершено' || r.EndDate;
  const done = works.filter(w => w.EndDate).length;
  const workList = table(['Робота й майстер', 'Фактична ціна', 'Запчастини й постачальники', 'Стан роботи', 'Дати'],
    works.map(w => [
      `<strong>${h(w.WorkName)}</strong><small>${h(w.MechanicName)}</small>`,
      money(w.ActualPrice),
      w.parts.map(p => `<div class="part">${h(p.Name)}<small>${h(p.Supplier)}</small></div>`).join('') || '—',
      workState(w),
      !closed && !w.StartDate && !w.EndDate
        ? actionDate(`${url}/works/${w.RepairWorkID}/start`, r.StartDate, 'Розпочати')
        : `Початок · ${day(w.StartDate)}<small>Завершення · ${day(w.EndDate)}</small>`
    ]), 'Робіт ще не призначено.');
  let actions = '';
  if (!closed) {
    const lastDate = works.reduce((latest, w) => w.EndDate > latest ? w.EndDate : latest, r.StartDate);
    actions = assignment(url, types, mechanics, parts) + `<section class="pad close">
      <h2>Закриття ремонту</h2>
      ${done < works.length ? '<p>Закриття буде доступне після завершення всіх робіт.</p>' :
        `<form class="action" method="post" action="${url}/close">
          ${!works.length ? '<label class="choice"><input type="checkbox" name="confirmEmpty" value="yes" required>Підтверджую закриття без робіт</label>' : ''}
          ${dateField('Дата закриття', lastDate)}
          <button>Закрити ремонт</button></form>`}
    </section>`;
  }
  return page('Ремонт №' + r.RepairID, `
    <a class="back" href="/admin">← Активні ремонти</a>
    <div class="heading"><h1>Ремонт №${r.RepairID} ${status(r.Status)}</h1>
      <a class="outline" href="${history}">Історія авто →</a></div>
    <section class="summary pad">
      <div><small>Автомобіль</small>${vehicle(r)}<small>${r.ManufactureYear} р. · ${h(r.ClientName)}</small></div>
      <div><small>Прийнято</small><strong>${day(r.StartDate)}</strong><small>Закрито · ${day(r.EndDate)}</small></div>
      <div><small>Виконано робіт</small><strong>${done} із ${works.length}</strong>
        <progress aria-label="Прогрес робіт" value="${done}" max="${works.length || 1}"></progress></div>
      <div><small>Вартість робіт</small><strong class="amount">${money(total)}</strong><small>Без вартості запчастин</small></div>
    </section>
    <section><h2 class="pad">Призначені роботи</h2>${workList}</section>
    ${actions}`);
}

function mine(result, types, mechanicId, term, state) {
  const { rows: works } = result;
  const states = { all: 'Усі', assigned: 'Призначені', active: 'У роботі', done: 'Виконані' };
  const list = table(['Робота', 'Автомобіль', 'Ремонт', 'Початок', 'Завершення'],
    works.map(w => [
      `<strong>${h(w.WorkName)}</strong><small>Робота №${w.RepairWorkID}</small>${workState(w)}`,
      `${vehicle(w)}<small>${w.ManufactureYear} р.</small>`,
      `<strong>№${w.RepairID}</strong> ${status(w.Status)}
       <small>Прийнято · ${day(w.Received)}</small>${w.Closed ? `<small>Закрито · ${day(w.Closed)}</small>` : ''}`,
      day(w.StartDate),
      w.StartDate && !w.EndDate && !w.Closed && w.Status !== 'Завершено'
        ? actionDate(`/mechanic/works/${w.RepairWorkID}/finish`, w.StartDate, 'Виконано')
        : day(w.EndDate)
    ]), term || state !== 'all' ? 'За цими умовами робіт не знайдено.' : 'Вам ще не призначено робіт.');
  const catalog = table(['Вид роботи', 'Базова ціна', 'Норма, год'],
    types.map(t => [h(t.Name), money(t.BasePrice), t.StandardDuration.replace('.', ',')]), 'Видів робіт немає.');
  return page('Мої роботи', `<h1>Мої роботи</h1>
    <section>
      <form class="search pad work-filter" method="get" action="/mechanic">
        <input name="q" type="search" aria-label="Пошук робіт" placeholder="Вид роботи, авто, № роботи чи ремонту"
          maxlength="152" value="${h(term)}">
        <select name="state" aria-label="Стан роботи">
          ${Object.entries(states).map(([key, label]) =>
            `<option value="${key}" ${key === state ? 'selected' : ''}>${label}</option>`).join('')}
        </select>
        <button class="outline">Застосувати</button>
        ${term || state !== 'all' ? '<a href="/mechanic">Очистити</a>' : ''}
      </form>
      ${list}${pagination(result, '/mechanic', { q: term, state })}
    </section><details class="panel"><summary>Види робіт</summary>${catalog}</details>`,
    'mine', mechanicId);
}

function error(message, back) {
  return `<!doctype html><html lang="uk"><head><meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Дію відхилено</title><link rel="stylesheet" href="/workshop.css"></head>
    <body><main class="shell"><section class="pad stack">
    <h1>Дію відхилено</h1><p role="alert">${h(message)}</p>
    <a class="outline" href="${back}">Повернутися до списку</a></section></main></body></html>`;
}

module.exports = { today, active, clients, intake, catalog, card, mine, error };
