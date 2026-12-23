-- Відтворює додаткові синтетичні записи, створені під час тестування вебзастосунку.
-- Виконувати один раз після setup.ps1, до demo-catalogs.sql, без --force.
USE auto_workshop_web;
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
START TRANSACTION;

SET @ready = (
    DATABASE() = 'auto_workshop_web' AND @@SESSION.foreign_key_checks = 1
    AND (SELECT COUNT(*) = 5 AND MIN(ClientID) = 1 AND MAX(ClientID) = 5 FROM client)
    AND (SELECT COUNT(*) = 7 AND MIN(CarID) = 1 AND MAX(CarID) = 7 FROM car)
    AND (SELECT COUNT(*) = 5 AND MIN(MechanicID) = 1 AND MAX(MechanicID) = 5 FROM mechanic)
    AND (SELECT COUNT(*) = 3 AND MIN(SupplierID) = 1 AND MAX(SupplierID) = 3 FROM supplier)
    AND (SELECT COUNT(*) = 10 AND MIN(SparePartID) = 1 AND MAX(SparePartID) = 10 FROM sparepart)
    AND (SELECT COUNT(*) = 8 AND MIN(WorkTypeID) = 1 AND MAX(WorkTypeID) = 8 FROM worktype)
    AND (SELECT COUNT(*) = 10 AND MIN(RepairID) = 1 AND MAX(RepairID) = 10 FROM repair)
    AND (SELECT COUNT(*) = 24 AND MIN(RepairWorkID) = 1 AND MAX(RepairWorkID) = 24 FROM repairwork)
    AND (SELECT COUNT(*) = 15 FROM repairworkpart)
    AND (SELECT COUNT(*) = 3 AND MAX(LogID) = 3 FROM repairwork_log)
);

SELECT @ready AS initial_state_ok;

INSERT INTO client (ClientID, LastName, FirstName, MiddleName, Address, Phone)
SELECT * FROM (VALUES
    ROW(6,'Тестовий','Марко','Іванович','м. Київ, вул. Тестова, 3','+380000000003'),
    ROW(7,'Петренко','Денис','Олегович','м. Суми, вул. Курська, 7','+380000000017')
) AS v WHERE @ready;
SET @clients = ROW_COUNT();

INSERT INTO car (CarID, Brand, RegistrationNumber, ManufactureYear, ClientID)
SELECT * FROM (VALUES
    ROW(8,'Skoda Octavia','AW0303TT',2019,6),
    ROW(9,'Mazda 3','ВМ0440СР',2011,7)
) AS v WHERE @ready;
SET @cars = ROW_COUNT();

INSERT INTO supplier (SupplierID, Name, Phone)
SELECT 4,'АвтоТест Сервіс','+380000000005' WHERE @ready;
SET @suppliers = ROW_COUNT();

INSERT INTO worktype (WorkTypeID, Name, BasePrice, StandardDuration)
SELECT 9,'Заміна фільтра салону',275.00,0.50 WHERE @ready;
SET @types = ROW_COUNT();

INSERT INTO sparepart (SparePartID, Name, SupplierID)
SELECT 11,'Вугільний фільтр салону',4 WHERE @ready;
SET @parts = ROW_COUNT();

INSERT INTO repair (RepairID, StartDate, CarID)
SELECT * FROM (VALUES
    ROW(11,'2026-12-21',6),
    ROW(12,'2026-12-23',8)
) AS v WHERE @ready;
SET @repairs = ROW_COUNT();

INSERT INTO repairwork (RepairWorkID, ActualPrice, RepairID, WorkTypeID, MechanicID)
SELECT * FROM (VALUES
    ROW(26,623.47,11,1,1),
    ROW(27,237.50,12,9,5)
) AS v WHERE @ready;
SET @works = ROW_COUNT();

INSERT INTO repairworkpart (RepairWorkID, SparePartID)
SELECT * FROM (VALUES ROW(26,1),ROW(26,2),ROW(27,11)) AS v WHERE @ready;
SET @links = ROW_COUNT();

-- Журнал автоматично формується штатними тригерами.
UPDATE repairwork SET StartDate = CASE RepairWorkID
    WHEN 26 THEN '2026-12-22' WHEN 27 THEN '2026-12-23' END
WHERE @ready AND RepairWorkID IN (26,27);
SET @started = ROW_COUNT();

UPDATE repairwork SET EndDate = '2026-12-23'
WHERE @ready AND RepairWorkID IN (26,27);
SET @completed = ROW_COUNT();

UPDATE repair SET Status = 'Завершено', EndDate = '2026-12-23'
WHERE @ready AND RepairID IN (11,12);
SET @closed = ROW_COUNT();

SET @finish = IF(
    @ready AND @clients = 2 AND @cars = 2 AND @suppliers = 1 AND @types = 1 AND @parts = 1
    AND @repairs = 2 AND @works = 2 AND @links = 3
    AND @started = 2 AND @completed = 2 AND @closed = 2
    AND (SELECT COUNT(*) = 12 AND SUM(CRC32(JSON_ARRAY(RepairID, CarID, StartDate, EndDate, Status))) = 21790443784 FROM repair)
    AND (SELECT COUNT(*) = 26 AND SUM(CRC32(JSON_ARRAY(RepairWorkID, RepairID, MechanicID, WorkTypeID, StartDate, EndDate, ActualPrice))) = 54248750020 FROM repairwork)
    AND (SELECT COUNT(*) = 18 AND SUM(CRC32(JSON_ARRAY(RepairWorkID, SparePartID))) = 41656140394 FROM repairworkpart)
    AND (SELECT COUNT(*) = 9 AND SUM(OperationType = 'INSERT') = 3
         AND SUM(OperationType = 'UPDATE') = 5 AND SUM(OperationType = 'DELETE') = 1 FROM repairwork_log),
    'COMMIT', 'ROLLBACK'
);
PREPARE finish_baseline FROM @finish;
EXECUTE finish_baseline;
DEALLOCATE PREPARE finish_baseline;

SELECT @finish AS transaction_result;
