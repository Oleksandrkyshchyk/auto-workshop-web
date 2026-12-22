-- MySQL 8.4. Звірка відразу після db/setup.ps1. Запускати без паралельного запису.
-- src = auto_workshop_security, web = auto_workshop_web. Усі запити лише для читання.
-- DIFF означає розбіжність. CHECK MODE нижче стосується контексту виконання коду.

-- 1. Інвентаризація. Службова web_user врахована тільки в очікуваннях для web.
SELECT item, src_n, web_n, expected_src, expected_web,
       IF(src_n = expected_src AND web_n = expected_web, 'OK', 'DIFF') AS result
FROM (
    SELECT 'base tables' AS item, 12 AS expected_src, 13 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.TABLES WHERE TABLE_TYPE = 'BASE TABLE'
    UNION ALL
    SELECT 'base columns' AS item, 57 AS expected_src, 62 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.COLUMNS WHERE TABLE_NAME <> 'active_repairs_view'
    UNION ALL
    SELECT 'primary keys' AS item, 12 AS expected_src, 13 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.TABLE_CONSTRAINTS WHERE CONSTRAINT_TYPE = 'PRIMARY KEY'
    UNION ALL
    SELECT 'unique keys' AS item, 1 AS expected_src, 3 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.TABLE_CONSTRAINTS WHERE CONSTRAINT_TYPE = 'UNIQUE'
    UNION ALL
    SELECT 'foreign keys' AS item, 8 AS expected_src, 9 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.TABLE_CONSTRAINTS WHERE CONSTRAINT_TYPE = 'FOREIGN KEY'
    UNION ALL
    SELECT 'checks' AS item, 21 AS expected_src, 22 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.TABLE_CONSTRAINTS WHERE CONSTRAINT_TYPE = 'CHECK'
    UNION ALL
    SELECT 'indexes' AS item, 22 AS expected_src, 25 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.STATISTICS WHERE SEQ_IN_INDEX = 1
    UNION ALL
    SELECT 'partitions' AS item, 4 AS expected_src, 4 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.PARTITIONS WHERE PARTITION_NAME IS NOT NULL
    UNION ALL
    SELECT 'views' AS item, 1 AS expected_src, 1 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.VIEWS
    UNION ALL
    SELECT 'triggers' AS item, 3 AS expected_src, 3 AS expected_web,
           COUNT(IF(TRIGGER_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TRIGGER_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.TRIGGERS
    UNION ALL
    SELECT 'procedures' AS item, 4 AS expected_src, 4 AS expected_web,
           COUNT(IF(ROUTINE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(ROUTINE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.ROUTINES WHERE ROUTINE_TYPE = 'PROCEDURE'
    UNION ALL
    SELECT 'functions' AS item, 1 AS expected_src, 1 AS expected_web,
           COUNT(IF(ROUTINE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(ROUTINE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.ROUTINES WHERE ROUTINE_TYPE = 'FUNCTION'
    UNION ALL
    SELECT 'web_user' AS item, 0 AS expected_src, 1 AS expected_web,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_security', 1, NULL)) AS src_n,
           COUNT(IF(TABLE_SCHEMA = 'auto_workshop_web', 1, NULL)) AS web_n
    FROM information_schema.TABLES WHERE TABLE_NAME = 'web_user' AND TABLE_TYPE = 'BASE TABLE'
) AS inventory;

-- 2. Точні COUNT(*) і різниця за всіма стовпцями без показу вмісту записів.
-- За рівних кількостей порожній EXCEPT ALL в одному напрямку достатній для рівності.
-- Порівняння рядків використовує правила зіставлення відповідних стовпців MySQL.
SELECT COALESCE(tbl, 'TOTAL') AS table_name, SUM(expected_n) AS expected_n,
       SUM(src_n) AS src_n, SUM(web_n) AS web_n, SUM(missing_n) AS src_only,
       SUM(CAST(web_n AS SIGNED) - CAST(src_n AS SIGNED) + CAST(missing_n AS SIGNED)) AS web_only,
       IF(SUM(src_n <> web_n OR missing_n <> 0 OR src_n <> expected_n) = 0, 'OK', 'DIFF') AS result
FROM (
    SELECT 'client' AS tbl, 5 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.client) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.client) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.client
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.client) AS delta) AS missing_n
    UNION ALL
    SELECT 'car' AS tbl, 7 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.car) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.car) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.car
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.car) AS delta) AS missing_n
    UNION ALL
    SELECT 'mechanic' AS tbl, 5 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.mechanic) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.mechanic) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.mechanic
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.mechanic) AS delta) AS missing_n
    UNION ALL
    SELECT 'supplier' AS tbl, 3 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.supplier) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.supplier) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.supplier
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.supplier) AS delta) AS missing_n
    UNION ALL
    SELECT 'sparepart' AS tbl, 10 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.sparepart) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.sparepart) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.sparepart
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.sparepart) AS delta) AS missing_n
    UNION ALL
    SELECT 'worktype' AS tbl, 8 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.worktype) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.worktype) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.worktype
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.worktype) AS delta) AS missing_n
    UNION ALL
    SELECT 'repair' AS tbl, 10 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.repair) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.repair) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.repair
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.repair) AS delta) AS missing_n
    UNION ALL
    SELECT 'repairwork' AS tbl, 24 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.repairwork) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.repairwork) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.repairwork
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.repairwork) AS delta) AS missing_n
    UNION ALL
    SELECT 'repairworkpart' AS tbl, 15 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.repairworkpart) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.repairworkpart) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.repairworkpart
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.repairworkpart) AS delta) AS missing_n
    UNION ALL
    SELECT 'repairwork_log' AS tbl, 3 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.repairwork_log) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.repairwork_log) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.repairwork_log
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.repairwork_log) AS delta) AS missing_n
    UNION ALL
    SELECT 'repair_partitioned' AS tbl, 10 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.repair_partitioned) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.repair_partitioned) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.repair_partitioned
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.repair_partitioned) AS delta) AS missing_n
    UNION ALL
    SELECT 'client_phone_encrypted' AS tbl, 5 AS expected_n,
           (SELECT COUNT(*) FROM auto_workshop_security.client_phone_encrypted) AS src_n,
           (SELECT COUNT(*) FROM auto_workshop_web.client_phone_encrypted) AS web_n,
           (SELECT COUNT(*) FROM (SELECT * FROM auto_workshop_security.client_phone_encrypted
                                  EXCEPT ALL SELECT * FROM auto_workshop_web.client_phone_encrypted) AS delta) AS missing_n
) AS actual
GROUP BY tbl WITH ROLLUP;

-- 3. Вебобліковки. Не повертати логіни, хеші, персональні дані або значення ключів сесій.
SELECT u.*,
       IF(total_n = 3 AND admins = 1 AND mechanics = 2 AND linked = 2 AND distinct_ids = 2
          AND logins = 3 AND hashes = 3 AND valid_format = 3, 'OK', 'DIFF') AS result
FROM (
    SELECT COUNT(*) AS total_n,
           COUNT(IF(w.Role = 'admin' AND w.MechanicID IS NULL, 1, NULL)) AS admins,
           COUNT(IF(w.Role = 'mechanic', 1, NULL)) AS mechanics,
           COUNT(IF(w.Role = 'mechanic', m.MechanicID, NULL)) AS linked,
           COUNT(DISTINCT w.MechanicID) AS distinct_ids,
           COUNT(DISTINCT NULLIF(TRIM(w.Login), '')) AS logins,
           COUNT(DISTINCT w.PasswordHash) AS hashes,
           SUM(REGEXP_LIKE(w.PasswordHash, '^scrypt[$][0-9a-f]{32}[$][0-9a-f]{128}$', 'c')) AS valid_format
    FROM auto_workshop_web.web_user AS w
    LEFT JOIN auto_workshop_web.mechanic AS m ON m.MechanicID = w.MechanicID
) AS u;

SELECT web_user_structure.*,
       IF(primary_id = 1 AND unique_login = 1 AND unique_mechanic = 1
          AND local_fk = 1 AND role_check = 1, 'OK', 'DIFF') AS result
FROM (
    SELECT COUNT(IF(INDEX_NAME = 'PRIMARY' AND only_col = 'UserID', 1, NULL)) AS primary_id,
           COUNT(IF(only_col = 'Login', 1, NULL)) AS unique_login,
           COUNT(IF(only_col = 'MechanicID', 1, NULL)) AS unique_mechanic,
           (SELECT COUNT(*) FROM information_schema.KEY_COLUMN_USAGE
            WHERE TABLE_SCHEMA = 'auto_workshop_web' AND TABLE_NAME = 'web_user'
              AND COLUMN_NAME = 'MechanicID' AND REFERENCED_TABLE_SCHEMA = 'auto_workshop_web'
              AND REFERENCED_TABLE_NAME = 'mechanic' AND REFERENCED_COLUMN_NAME = 'MechanicID') AS local_fk,
           (SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
            WHERE TABLE_SCHEMA = 'auto_workshop_web' AND TABLE_NAME = 'web_user'
              AND CONSTRAINT_NAME = 'chk_web_user_role' AND CONSTRAINT_TYPE = 'CHECK'
              AND ENFORCED = 'YES') AS role_check
    FROM (
        SELECT INDEX_NAME, MAX(COLUMN_NAME) AS only_col
        FROM information_schema.STATISTICS
        WHERE TABLE_SCHEMA = 'auto_workshop_web' AND TABLE_NAME = 'web_user'
          AND NON_UNIQUE = 0 AND SUB_PART IS NULL
        GROUP BY INDEX_NAME HAVING COUNT(*) = 1
    ) AS single_keys
) AS web_user_structure;

SHOW CREATE TABLE auto_workshop_web.web_user;

-- 4. Зіставлення за назвою та визначенням в обидва боки. Для web_user див. розділ 3.
-- Порядок стовпців, частини складених ключів і межі секцій входять до порівняння.
-- Пробіли та переноси рядків у текстах підпрограм і тригерів нормалізовано.
SELECT kind, SUM(src_n) AS src_items, SUM(web_n) AS web_items,
       IF(SUM(bad) = 0, 'OK', 'DIFF') AS result, SUM(bad) AS differences,
       GROUP_CONCAT(IF(bad, object_id, NULL) ORDER BY object_id SEPARATOR ', ') AS affected
FROM (
    SELECT kind, object_id,
           SUM(db_name = 'auto_workshop_security') AS src_n,
           SUM(db_name = 'auto_workshop_web') AS web_n,
           (COUNT(DISTINCT db_name) <> 2 OR COUNT(DISTINCT signature_bytes) <> 1) AS bad
    FROM (
    SELECT 'table' AS kind, TABLE_SCHEMA AS db_name,
           CONCAT_WS('.', TABLE_NAME) AS object_id,
           CAST(JSON_ARRAY(TABLE_TYPE, ENGINE, TABLE_COLLATION, ROW_FORMAT) AS BINARY) AS signature_bytes
    FROM information_schema.TABLES
    WHERE TABLE_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web') AND TABLE_NAME <> 'web_user'
      AND TABLE_TYPE = 'BASE TABLE'
    UNION ALL
    SELECT IF(TABLE_NAME = 'active_repairs_view', 'view column', 'column') AS kind, TABLE_SCHEMA AS db_name,
           CONCAT_WS('.', TABLE_NAME, COLUMN_NAME) AS object_id,
           CAST(JSON_ARRAY(ORDINAL_POSITION, COLUMN_TYPE, IS_NULLABLE, COLUMN_DEFAULT,
                      EXTRA, GENERATION_EXPRESSION, CHARACTER_SET_NAME, COLLATION_NAME) AS BINARY) AS signature_bytes
    FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web') AND TABLE_NAME <> 'web_user'
    UNION ALL
    SELECT 'index part' AS kind, TABLE_SCHEMA AS db_name,
           CONCAT_WS('.', TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX) AS object_id,
           CAST(JSON_ARRAY(COLUMN_NAME, EXPRESSION, NON_UNIQUE, INDEX_TYPE, SUB_PART, COLLATION, IS_VISIBLE) AS BINARY) AS signature_bytes
    FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web') AND TABLE_NAME <> 'web_user'
    UNION ALL
    SELECT 'FK' AS kind, k.TABLE_SCHEMA AS db_name,
           CONCAT_WS('.', k.TABLE_NAME, k.CONSTRAINT_NAME, k.ORDINAL_POSITION) AS object_id,
           CAST(JSON_ARRAY(k.COLUMN_NAME, k.REFERENCED_TABLE_SCHEMA = k.TABLE_SCHEMA,
                      k.REFERENCED_TABLE_NAME, k.REFERENCED_COLUMN_NAME, r.UPDATE_RULE, r.DELETE_RULE) AS BINARY) AS signature_bytes
    FROM information_schema.KEY_COLUMN_USAGE AS k
    JOIN information_schema.REFERENTIAL_CONSTRAINTS AS r
      ON r.CONSTRAINT_SCHEMA = k.TABLE_SCHEMA AND r.TABLE_NAME = k.TABLE_NAME
     AND r.CONSTRAINT_NAME = k.CONSTRAINT_NAME
    WHERE k.TABLE_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web') AND k.TABLE_NAME <> 'web_user'
    UNION ALL
    SELECT 'CHECK' AS kind, t.TABLE_SCHEMA AS db_name,
           CONCAT_WS('.', t.TABLE_NAME, t.CONSTRAINT_NAME) AS object_id,
           CAST(JSON_ARRAY(c.CHECK_CLAUSE, t.ENFORCED) AS BINARY) AS signature_bytes
    FROM information_schema.TABLE_CONSTRAINTS AS t
    JOIN information_schema.CHECK_CONSTRAINTS AS c
      ON c.CONSTRAINT_SCHEMA = t.CONSTRAINT_SCHEMA AND c.CONSTRAINT_NAME = t.CONSTRAINT_NAME
    WHERE t.TABLE_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web') AND t.TABLE_NAME <> 'web_user' AND t.CONSTRAINT_TYPE = 'CHECK'
    UNION ALL
    SELECT 'partition' AS kind, TABLE_SCHEMA AS db_name,
           CONCAT_WS('.', TABLE_NAME, PARTITION_NAME) AS object_id,
           CAST(JSON_ARRAY(PARTITION_ORDINAL_POSITION, PARTITION_METHOD, PARTITION_EXPRESSION,
                      PARTITION_DESCRIPTION, SUBPARTITION_NAME) AS BINARY) AS signature_bytes
    FROM information_schema.PARTITIONS
    WHERE TABLE_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web') AND TABLE_NAME <> 'web_user' AND PARTITION_NAME IS NOT NULL
    UNION ALL
    SELECT 'view' AS kind, TABLE_SCHEMA AS db_name,
           CONCAT_WS('.', TABLE_NAME) AS object_id,
           CAST(JSON_ARRAY(REPLACE(VIEW_DEFINITION, CONCAT(CHAR(96), TABLE_SCHEMA, CHAR(96), '.'), ''),
                      CHECK_OPTION, SECURITY_TYPE, IS_UPDATABLE) AS BINARY) AS signature_bytes
    FROM information_schema.VIEWS
    WHERE TABLE_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web') AND TABLE_NAME <> 'web_user'
    UNION ALL
    SELECT 'view dependency' AS kind, VIEW_SCHEMA AS db_name,
           CONCAT_WS('.', VIEW_NAME, TABLE_NAME) AS object_id,
           CAST(JSON_ARRAY(TABLE_SCHEMA = VIEW_SCHEMA) AS BINARY) AS signature_bytes
    FROM information_schema.VIEW_TABLE_USAGE
    WHERE VIEW_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web')
    UNION ALL
    SELECT 'trigger' AS kind, TRIGGER_SCHEMA AS db_name,
           CONCAT_WS('.', TRIGGER_NAME) AS object_id,
           CAST(JSON_ARRAY(EVENT_OBJECT_SCHEMA = TRIGGER_SCHEMA, EVENT_OBJECT_TABLE, EVENT_MANIPULATION,
                      ACTION_TIMING, ACTION_ORDER, ACTION_ORIENTATION,
                      REGEXP_REPLACE(ACTION_STATEMENT, '[[:space:]]+', ' ')) AS BINARY) AS signature_bytes
    FROM information_schema.TRIGGERS
    WHERE TRIGGER_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web')
    UNION ALL
    SELECT 'routine' AS kind, ROUTINE_SCHEMA AS db_name,
           CONCAT_WS('.', ROUTINE_TYPE, ROUTINE_NAME) AS object_id,
           CAST(JSON_ARRAY(DTD_IDENTIFIER, IS_DETERMINISTIC, SQL_DATA_ACCESS, SECURITY_TYPE,
                      REGEXP_REPLACE(ROUTINE_DEFINITION, '[[:space:]]+', ' ')) AS BINARY) AS signature_bytes
    FROM information_schema.ROUTINES
    WHERE ROUTINE_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web')
    UNION ALL
    SELECT 'parameter' AS kind, SPECIFIC_SCHEMA AS db_name,
           CONCAT_WS('.', SPECIFIC_NAME, ORDINAL_POSITION) AS object_id,
           CAST(JSON_ARRAY(PARAMETER_MODE, PARAMETER_NAME, DTD_IDENTIFIER, CHARACTER_SET_NAME, COLLATION_NAME) AS BINARY) AS signature_bytes
    FROM information_schema.PARAMETERS
    WHERE SPECIFIC_SCHEMA IN ('auto_workshop_security', 'auto_workshop_web')
    ) AS definitions
    GROUP BY kind, object_id
) AS compared
GROUP BY kind ORDER BY kind;

-- 5. Залежності мають залишатися в межах відповідної схеми.
SELECT VIEW_SCHEMA AS db_name, VIEW_NAME,
       GROUP_CONCAT(CONCAT(TABLE_SCHEMA, '.', TABLE_NAME) ORDER BY TABLE_NAME) AS dependencies,
       IF(COUNT(*) = 3 AND SUM(TABLE_SCHEMA = VIEW_SCHEMA) = 3
          AND COUNT(DISTINCT IF(TABLE_NAME IN ('car','client','repair'), TABLE_NAME, NULL)) = 3,
          'OK', 'DIFF') AS result
FROM information_schema.VIEW_TABLE_USAGE
WHERE VIEW_SCHEMA IN ('auto_workshop_security','auto_workshop_web') AND VIEW_NAME = 'active_repairs_view'
GROUP BY VIEW_SCHEMA, VIEW_NAME;

SELECT TRIGGER_SCHEMA AS db_name, TRIGGER_NAME, EVENT_MANIPULATION AS operation,
       IF(EVENT_OBJECT_SCHEMA = TRIGGER_SCHEMA AND EVENT_OBJECT_TABLE = 'repairwork'
          AND ACTION_TIMING = 'AFTER'
          AND REGEXP_LIKE(REPLACE(ACTION_STATEMENT, CHAR(96), ''),
              CONCAT('^INSERT[[:space:]]+INTO[[:space:]]+(', TRIGGER_SCHEMA, '[.])?repairwork_log[[:space:]]*[(]'), 'i'),
          'OK', 'DIFF') AS local_log
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA IN ('auto_workshop_security','auto_workshop_web')
ORDER BY TRIGGER_NAME, TRIGGER_SCHEMA;

SELECT ROUTINE_SCHEMA AS db_name, ROUTINE_TYPE, ROUTINE_NAME,
       IF(ROUTINE_DEFINITION IS NOT NULL AND NOT REGEXP_LIKE(REPLACE(ROUTINE_DEFINITION, CHAR(96), ''),
          'auto_workshop[a-z0-9_]*[[:space:]]*[.]', 'i'), 'OK', 'REVIEW') AS unqualified_sql
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA IN ('auto_workshop_security','auto_workshop_web')
ORDER BY ROUTINE_TYPE, ROUTINE_NAME, ROUTINE_SCHEMA;

-- 6. Контекст створення окремо від коду. Не виводимо імена облікових записів DEFINER.
SELECT kind, object_name,
       IF(COUNT(DISTINCT db_name) = 2 AND COUNT(DISTINCT owner_name) = 1, 'OK', 'REVIEW') AS same_definer,
       IF(COUNT(DISTINCT mode_list) = 1, 'OK', 'CHECK MODE') AS mode_result
FROM (
    SELECT ROUTINE_TYPE AS kind, ROUTINE_NAME AS object_name, ROUTINE_SCHEMA AS db_name,
           DEFINER AS owner_name, CAST(SQL_MODE AS CHAR) AS mode_list
    FROM information_schema.ROUTINES
    UNION ALL
    SELECT 'TRIGGER', TRIGGER_NAME, TRIGGER_SCHEMA, DEFINER, CAST(SQL_MODE AS CHAR)
    FROM information_schema.TRIGGERS
    UNION ALL
    SELECT 'VIEW', TABLE_NAME, TABLE_SCHEMA, DEFINER, 'n/a'
    FROM information_schema.VIEWS
) AS context_info
WHERE db_name IN ('auto_workshop_security','auto_workshop_web')
GROUP BY kind, object_name ORDER BY kind, object_name;

-- 7. Наступне значення саме InnoDB. TABLES.AUTO_INCREMENT може повертати кешовані дані.
-- Спочатку читаємо таблиці (розділ 2). Для INNODB_TABLESTATS потрібне право PROCESS.
-- Якщо лічильник ще не ініціалізовано, перевірити SHOW CREATE TABLE наприкінці.
SELECT tbl, src_next, web_next,
       CASE WHEN web_next IS NULL OR web_next = 0 THEN 'REVIEW'
            WHEN tbl = 'web_user' THEN IF(src_next IS NULL AND web_next = 4, 'OK', 'DIFF')
            WHEN src_next IS NULL OR src_next = 0 THEN 'REVIEW'
            WHEN src_next <> web_next THEN 'DIFF'
            WHEN tbl = 'repairwork' AND web_next <= 25 THEN 'DIFF'
            ELSE 'OK' END AS result
FROM (
    SELECT col.TABLE_NAME AS tbl,
           MAX(IF(col.TABLE_SCHEMA = 'auto_workshop_security', st.AUTOINC, NULL)) AS src_next,
           MAX(IF(col.TABLE_SCHEMA = 'auto_workshop_web', st.AUTOINC, NULL)) AS web_next
    FROM information_schema.COLUMNS AS col
    LEFT JOIN information_schema.INNODB_TABLESTATS AS st
      ON CAST(st.NAME AS BINARY) = CAST(CONCAT(col.TABLE_SCHEMA, '/', col.TABLE_NAME) AS BINARY)
    WHERE col.TABLE_SCHEMA IN ('auto_workshop_security','auto_workshop_web')
      AND col.EXTRA LIKE '%auto_increment%'
    GROUP BY col.TABLE_NAME
) AS counters ORDER BY tbl;

SELECT h.*, st.AUTOINC AS web_next,
       CASE WHEN st.AUTOINC IS NULL OR st.AUTOINC = 0 THEN 'REVIEW'
            WHEN h.deleted_25 > 0 AND h.reused_25 = 0
                 AND st.AUTOINC > GREATEST(25, h.max_work, h.max_logged) THEN 'OK'
            ELSE 'DIFF' END AS history_safe
FROM (
    SELECT (SELECT MAX(RepairWorkID) FROM auto_workshop_web.repairwork) AS max_work,
           (SELECT MAX(RepairWorkID) FROM auto_workshop_web.repairwork_log) AS max_logged,
           (SELECT COUNT(*) FROM auto_workshop_web.repairwork_log
            WHERE RepairWorkID = 25 AND OperationType = 'DELETE') AS deleted_25,
           (SELECT COUNT(*) FROM auto_workshop_web.repairwork WHERE RepairWorkID = 25) AS reused_25
) AS h
LEFT JOIN information_schema.INNODB_TABLESTATS AS st ON st.NAME = 'auto_workshop_web/repairwork';

SHOW CREATE TABLE auto_workshop_security.repairwork;
SHOW CREATE TABLE auto_workshop_web.repairwork;
