function requireValue(condition, message, status = 400) {
  if (!condition) throw Object.assign(new Error(message), { status });
}

function id(value) {
  requireValue(typeof value === 'string' && /^[1-9]\d{0,9}$/.test(value)
    && Number(value) <= 4294967295, 'Некоректний ідентифікатор.');
  return Number(value);
}

function price(value) {
  requireValue(typeof value === 'string' && /^\d{1,8}([.,]\d{1,2})?$/.test(value),
    'Вкажіть ціну від 0,00 до 99 999 999,99 грн із точністю до копійок.');
  return value.replace(',', '.');
}

module.exports = { requireValue, id, price };
