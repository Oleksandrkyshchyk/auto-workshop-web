for (const select of document.querySelectorAll('select[data-auto]')) {
  select.addEventListener('change', () => select.form.requestSubmit());
  select.form.querySelector('button').hidden = true;
}

const kind = document.querySelector('select[name="typeId"]');
if (kind) {
  const price = kind.form.elements.actualPrice;
  const hint = document.getElementById('base-price');
  kind.addEventListener('change', () => {
    const { base, hours } = kind.selectedOptions[0].dataset;
    price.value = base.replace('.', ',');
    hint.textContent = 'Базова ціна ' + price.value + ' грн · Норма ' + hours.replace('.', ',') + ' год';
  });
}
