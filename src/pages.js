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
    [['repairs', '/admin', 'Ремонти'], ['intake', '/admin/intake', 'Приймання й історія']];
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

function intake(clients, clientId, cars, car, history) {
  const chooseClient = `<form method="get" action="/admin/intake">
    <label>Клієнт<select name="clientId" data-auto required>
      <option disabled ${!clientId ? 'selected' : ''} value="">Виберіть клієнта</option>
      ${clients.map(c => `<option value="${c.ClientID}" ${c.ClientID === clientId ? 'selected' : ''}>
        ${h(c.FullName)} · №${c.ClientID}</option>`).join('')}
    </select></label><button class="outline">Вибрати клієнта</button></form>`;
  const chooseCar = !clientId ? '<p>Спочатку виберіть власника автомобіля.</p>' :
    !cars.length ? '<p>У клієнта немає зареєстрованих автомобілів.</p>' :
    `<form method="get" action="/admin/intake"><input type="hidden" name="clientId" value="${clientId}">
    <label>Автомобіль<select name="carId" data-auto required>
      <option disabled ${!car ? 'selected' : ''} value="">Виберіть авто</option>
      ${cars.map(c => `<option value="${c.CarID}" ${c.CarID === car?.CarID ? 'selected' : ''}>
        ${h(c.Brand)} · ${h(c.RegistrationNumber)} · ${c.ManufactureYear} р.</option>`).join('')}
    </select></label><button class="outline">Показати історію</button></form>`;
  const receive = car ? `<form class="receive" method="post" action="/admin/repairs">
    <input type="hidden" name="clientId" value="${clientId}">
    <input type="hidden" name="carId" value="${car.CarID}">
    ${dateField('Дата приймання')}<button>Зареєструвати ремонт</button>
  </form>` : '';
  const list = table(['Ремонт','Прийнято','Закрито','Стан','Картка'],
    history.slice().reverse().map(r => ['№' + r.RepairID, day(r.StartDate), day(r.EndDate),
      status(r.Status), openRepair(r)]),
    car ? 'Цей автомобіль ще не має звернень.' : 'Виберіть автомобіль, щоб побачити всі звернення.');
  return page('Приймання й історія', `<h1>Приймання й історія</h1><div class="split">
    <section class="pad stack"><h2>Нове звернення</h2>${chooseClient}${chooseCar}${receive}</section>
    <section><div class="pad"><h2>Історія ремонтів</h2>
      ${car ? `<p>${vehicle(car)}</p>` : ''}</div>${list}</section></div>`, 'intake');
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
        <label>Вид роботи<select name="typeId" required>
          <option value="" disabled selected>Виберіть роботу</option>
          ${types.map(t => `<option value="${t.WorkTypeID}" data-base="${t.BasePrice}" data-hours="${t.StandardDuration}">${h(t.Name)} · ${money(t.BasePrice)}</option>`).join('')}
        </select><small id="base-price"></small></label>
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

function mine(works, types, mechanicId) {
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
    ]), 'Вам ще не призначено робіт.');
  const catalog = table(['Вид роботи', 'Базова ціна', 'Норма, год'],
    types.map(t => [h(t.Name), money(t.BasePrice), t.StandardDuration.replace('.', ',')]), 'Видів робіт немає.');
  return page('Мої роботи', `<h1>Мої роботи</h1>
    <section>${list}</section><details class="panel"><summary>Види робіт</summary>${catalog}</details>`,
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

module.exports = { today, active, intake, card, mine, error };
