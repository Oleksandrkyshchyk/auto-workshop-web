const express = require('express');
const session = require('express-session');
const path = require('node:path');
const { readFileSync } = require('node:fs');
const { verifyPassword } = require('./password');
const { checkConnection, findUser, pool } = require('./db');

const port = Number(process.env.PORT || 3000);
const secret = process.env.SESSION_SECRET;
if (!secret || secret.length < 32) throw new Error('Перевірте SESSION_SECRET у .env');

const app = express();
const publicDir = path.join(__dirname, '..', 'public');
const loginPage = readFileSync(path.join(publicDir, 'login.html'), 'utf8');
const homePage = readFileSync(path.join(publicDir, 'home.html'), 'utf8');
const cookieName = 'aw.sid';
const hosts = new Set(['localhost:' + port, '127.0.0.1:' + port]);

app.disable('x-powered-by');
app.use((req, res, next) => {
  res.set({
    'Cache-Control': 'no-store',
    'Content-Security-Policy': "default-src 'self'; frame-ancestors 'none'; form-action 'self'; base-uri 'none'",
    'X-Content-Type-Options': 'nosniff'
  });
  const host = req.get('host');
  if (!hosts.has(host)) return res.sendStatus(403);
  if (req.method === 'POST' && req.get('origin') !== 'http://' + host) {
    return res.sendStatus(403);
  }
  next();
});

app.get('/style.css', (req, res) => res.sendFile(path.join(publicDir, 'style.css')));
app.get('/logo.svg', (req, res) => res.sendFile(path.join(publicDir, 'logo.svg')));
app.use(express.urlencoded({ extended: false, limit: '4kb', parameterLimit: 10 }));
app.use(session({
  name: cookieName,
  secret,
  resave: false,
  saveUninitialized: false,
  cookie: { httpOnly: true, sameSite: 'strict', maxAge: 2 * 60 * 60 * 1000 }
}));

function home(user) {
  return user.role === 'admin' ? '/admin' : '/mechanic';
}

app.get('/', (req, res) => {
  if (req.session.user) return res.redirect(home(req.session.user));
  res.send(loginPage);
});

app.post('/login', async (req, res, next) => {
  if (req.session.user) return res.redirect(303, home(req.session.user));
  const { login, password } = req.body || {};
  if (typeof login !== 'string' || !login.trim() || login.length > 64 ||
      typeof password !== 'string' || !password || password.length > 256) {
    return res.status(400).send(loginPage.replace('<!--error-->', 'Введіть логін і пароль.'));
  }

  const row = await findUser(login.trim());
  const valid = await verifyPassword(password, row?.PasswordHash);
  if (!valid || !row) {
    return res.status(401).send(loginPage.replace('<!--error-->', 'Неправильний логін або пароль.'));
  }
  const user = { id: row.UserID, role: row.Role, mechanicId: row.MechanicID };
  req.session.regenerate(err => {
    if (err) return next(err);
    req.session.user = user;
    req.session.save(err => err ? next(err) : res.redirect(303, home(user)));
  });
});

function requireRole(role) {
  return (req, res, next) => {
    const user = req.session.user;
    if (!user) return res.status(401).send(loginPage.replace('<!--error-->', 'Увійдіть у систему.'));
    if (user.role !== role) return res.status(403).send('Доступ заборонено.');
    next();
  };
}

app.get('/admin', requireRole('admin'), (req, res) => {
  res.send(homePage.replaceAll('{{role}}', 'Адміністратор'));
});

app.get('/mechanic', requireRole('mechanic'), (req, res) => {
  const { mechanicId } = req.session.user;
  res.send(homePage.replaceAll('{{role}}', 'Майстер №' + mechanicId));
});

app.post('/logout', (req, res, next) => {
  req.session.destroy(err => {
    if (err) return next(err);
    res.clearCookie(cookieName, { httpOnly: true, sameSite: 'strict' });
    res.redirect(303, '/');
  });
});

app.use((err, req, res, next) => {
  if (err.status >= 400 && err.status < 500) return res.sendStatus(err.status);
  console.error('Помилка запиту', err.code || err.name);
  res.status(500).send('Не вдалося виконати запит.');
});

async function start() {
  await checkConnection();
  app.listen(port, '127.0.0.1', () => {
    console.log('БД auto_workshop_web доступна. http://localhost:' + port);
  });
}

start().catch(async err => {
  console.error('Запуск не вдався', err.code || err.message);
  await pool.end();
  process.exitCode = 1;
});
