# Auto Workshop Web

Внутрішній вебзастосунок для адміністратора й майстрів автомайстерні. Призначений для обліку клієнтів, автомобілів і ремонтних робіт. Курсовий проєкт із реляційних баз даних, варіант №12.

## Стек

Node.js 24+, Express 5, express-session, mysql2, MySQL 8.4, HTML, CSS і JavaScript.

## Локальний запуск у Windows

Виконуйте команди в PowerShell із кореня репозиторію. Запустіть MySQL на `127.0.0.1:3306`.

### Перше налаштування

1. Встановіть залежності командою `npm ci`.
2. Створіть каталог `secrets` і збережіть у `secrets/mysql-public.pem` довірений відкритий RSA-ключ автентифікації локального сервера MySQL у форматі PEM.
3. Якщо схема `auto_workshop_web` та акаунт `aw_web` ще не створені, виконайте `.\db\setup.ps1`. У прихованому запиті введіть пароль MySQL для `root`.

Скрипт створює БД, облікові записи та локальні файли `.env` і `secrets/accounts.json`. Дані для входу у вебзастосунок містяться в `secrets/accounts.json`.

Після створення БД один раз надайте застосунку права для роботи з ремонтами з кореня репозиторію. Пароль MySQL вводьте у прихованому запиті.

```powershell
& "D:\Tools\MySQL\MySQL Server 8.4\bin\mysql.exe" --no-defaults --no-login-paths --host=127.0.0.1 --port=3306 --ssl-mode=REQUIRED --user=root --password --default-character-set=utf8mb4 --execute="source db/grants.sql"
```

Для форм клієнтів, авто й довідників підготуйте `secrets/demo-input.json` у форматі `secrets/accounts.json` з одним адміністратором і п’ятьма майстрами за їхніми `mechanicId`. Один раз виконайте `.\db\update-access.ps1`. Скрипт надасть права, оновить обліковки та замінить `secrets/accounts.json` підготовленим файлом.

### Запуск сервера

```powershell
npm start
```

Відкрийте [http://localhost:3000](http://localhost:3000). Щоб зупинити сервер, натисніть `Ctrl+C`.
