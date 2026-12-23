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

function searchWords(input) {
  return input.value.trim().toLowerCase().split(/\s+/);
}

const typeSearch = document.getElementById('type-search');
if (typeSearch) {
  const [prompt, ...options] = kind.options;
  const placeholder = prompt.textContent;
  typeSearch.addEventListener('input', () => {
    const words = searchWords(typeSearch);
    const matches = options.filter(option => {
      const name = option.textContent.slice(0, option.textContent.lastIndexOf(' · ')).toLowerCase();
      return words.every(word => name.includes(word));
    });
    const selected = kind.value;
    prompt.textContent = matches.length ? placeholder : 'Видів робіт не знайдено';
    kind.replaceChildren(prompt, ...matches);
    kind.value = matches.some(option => option.value === selected) ? selected : '';
    if (selected && !kind.value) {
      kind.form.elements.actualPrice.value = '';
      document.getElementById('base-price').textContent = '';
    }
  });
}

const partSearch = document.getElementById('part-search');
if (partSearch) {
  const cards = [...document.querySelectorAll('.parts .choice')];
  const chosen = document.getElementById('chosen-parts');
  const previous = document.getElementById('part-prev');
  const next = document.getElementById('part-next');
  const count = document.getElementById('part-count');
  const size = 8;
  let offset = 0;

  function partLabel(label) {
    return label.firstChild.textContent + ' · ' + label.querySelector('small').textContent;
  }

  function showParts() {
    const words = searchWords(partSearch);
    let total = 0;
    for (const card of cards) {
      const text = partLabel(card.querySelector('span')).toLowerCase();
      const matches = words.every(word => text.includes(word));
      card.hidden = !matches || total < offset || total >= offset + size;
      if (matches) total++;
    }
    count.textContent = total ? `${offset + 1}–${Math.min(offset + size, total)} з ${total}` : 'Запчастин не знайдено';
    previous.hidden = next.hidden = total <= size;
    previous.disabled = offset === 0;
    next.disabled = offset + size >= total;
  }

  function showChosen() {
    // Приховані картки залишаються у формі, тому всі позначені partId потраплять у запит.
    const checked = partSearch.form.querySelectorAll('input[name="partId"]:checked');
    chosen.hidden = !checked.length;
    chosen.replaceChildren(`Вибрано (${checked.length})`);
    for (const input of checked) {
      const name = partLabel(input.nextElementSibling);
      const remove = document.createElement('button');
      remove.type = 'button';
      remove.className = 'outline';
      remove.textContent = name + ' ×';
      remove.setAttribute('aria-label', 'Скасувати вибір: ' + name);
      remove.addEventListener('click', () => {
        input.checked = false;
        showChosen();
        partSearch.focus();
      });
      chosen.append(remove);
    }
  }

  partSearch.addEventListener('input', () => { offset = 0; showParts(); });
  previous.addEventListener('click', () => { offset -= size; showParts(); });
  next.addEventListener('click', () => { offset += size; showParts(); });
  document.querySelector('.parts').addEventListener('change', showChosen);
  showParts();
  showChosen();
}

for (const input of document.querySelectorAll('#assign input[type="search"]')) {
  input.addEventListener('keydown', event => {
    if (event.key === 'Enter') {
      event.preventDefault();
      if (input === typeSearch) kind.focus();
    }
  });
}
