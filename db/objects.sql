CREATE VIEW active_repairs_view AS
SELECT r.RepairID, c.Brand, c.RegistrationNumber,
       CONCAT_WS(' ', cl.LastName, cl.FirstName, cl.MiddleName) AS ClientName,
       r.StartDate, r.Status
FROM repair AS r
JOIN car AS c ON r.CarID = c.CarID
JOIN client AS cl ON c.ClientID = cl.ClientID
WHERE r.Status <> 'Завершено';

CREATE TRIGGER `trg_repairwork_insert` AFTER INSERT ON `repairwork` FOR EACH ROW INSERT INTO `repairwork_log`
    (RepairWorkID, RepairID, WorkTypeID, MechanicID,
     StartDate, EndDate, ActualPrice, OperationType)
VALUES
    (NEW.RepairWorkID, NEW.RepairID, NEW.WorkTypeID,
     NEW.MechanicID, NEW.StartDate, NEW.EndDate,
     NEW.ActualPrice, 'INSERT');

CREATE TRIGGER `trg_repairwork_update` AFTER UPDATE ON `repairwork` FOR EACH ROW INSERT INTO `repairwork_log`
    (RepairWorkID, RepairID, WorkTypeID, MechanicID,
     StartDate, EndDate, ActualPrice, OperationType)
VALUES
    (NEW.RepairWorkID, NEW.RepairID, NEW.WorkTypeID,
     NEW.MechanicID, NEW.StartDate, NEW.EndDate,
     NEW.ActualPrice, 'UPDATE');

CREATE TRIGGER `trg_repairwork_delete` AFTER DELETE ON `repairwork` FOR EACH ROW INSERT INTO `repairwork_log`
    (RepairWorkID, RepairID, WorkTypeID, MechanicID,
     StartDate, EndDate, ActualPrice, OperationType)
VALUES
    (OLD.RepairWorkID, OLD.RepairID, OLD.WorkTypeID,
     OLD.MechanicID, OLD.StartDate, OLD.EndDate,
     OLD.ActualPrice, 'DELETE');

CREATE FUNCTION `GetRepairTotalCost`(`p_RepairID` INT UNSIGNED) RETURNS decimal(14,2)
    READS SQL DATA
BEGIN
    DECLARE TotalCost DECIMAL(14,2);
    SELECT COALESCE(SUM(ActualPrice), 0.00)
    INTO TotalCost
    FROM repairwork
    WHERE RepairID = p_RepairID;
    RETURN TotalCost;
END;

CREATE PROCEDURE `DecryptClientPhone`(
    IN p_DemoID INT UNSIGNED,
    IN p_Key VARBINARY(32)
)
BEGIN
    SET SESSION block_encryption_mode = 'aes-256-cbc';
    SELECT
        DemoID,
        CONVERT(
            AES_DECRYPT(
                EncryptedPhone,
                p_Key,
                InitializationVector
            ) USING utf8mb4
        ) AS DecryptedPhone
    FROM client_phone_encrypted
    WHERE DemoID = p_DemoID;
END;

CREATE PROCEDURE `EncryptClientPhone`(
    IN p_Phone VARCHAR(20),
    IN p_Key VARBINARY(32)
)
BEGIN
    DECLARE v_IV BINARY(16);
    SET SESSION block_encryption_mode = 'aes-256-cbc';
    SET v_IV = RANDOM_BYTES(16);
    INSERT INTO client_phone_encrypted
        (EncryptedPhone, InitializationVector)
    VALUES
        (AES_ENCRYPT(p_Phone, p_Key, v_IV), v_IV);
END;

CREATE PROCEDURE `GetCarRepairHistory`(IN `p_CarID` INT UNSIGNED)
    READS SQL DATA
BEGIN
    SELECT r.RepairID,
           c.Brand,
           c.RegistrationNumber,
           r.StartDate,
           r.EndDate,
           r.Status
    FROM repair AS r
    JOIN car AS c ON r.CarID = c.CarID
    WHERE r.CarID = p_CarID
    ORDER BY r.StartDate, r.RepairID;
END;

CREATE PROCEDURE `GetRepairWorks`(IN `p_RepairID` INT UNSIGNED)
    READS SQL DATA
BEGIN
    SELECT rw.RepairWorkID,
           wt.Name AS WorkName,
           CONCAT_WS(' ', m.LastName, m.FirstName,
                     m.MiddleName) AS MechanicName,
           rw.StartDate,
           rw.EndDate,
           rw.ActualPrice
    FROM repairwork AS rw
    JOIN worktype AS wt ON rw.WorkTypeID = wt.WorkTypeID
    JOIN mechanic AS m ON rw.MechanicID = m.MechanicID
    WHERE rw.RepairID = p_RepairID
    ORDER BY rw.RepairWorkID;
END;
