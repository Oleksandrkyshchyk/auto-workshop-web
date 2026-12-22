-- Виконати після setup.ps1, який уже надає SELECT на web_user.
GRANT SELECT (ClientID, LastName, FirstName, MiddleName)
    ON auto_workshop_web.client TO 'aw_web'@'localhost';
GRANT SELECT ON auto_workshop_web.car TO 'aw_web'@'localhost';
GRANT SELECT ON auto_workshop_web.mechanic TO 'aw_web'@'localhost';
GRANT SELECT ON auto_workshop_web.worktype TO 'aw_web'@'localhost';
GRANT SELECT ON auto_workshop_web.sparepart TO 'aw_web'@'localhost';
GRANT SELECT (SupplierID, Name) ON auto_workshop_web.supplier TO 'aw_web'@'localhost';
GRANT SELECT ON auto_workshop_web.active_repairs_view TO 'aw_web'@'localhost';

GRANT SELECT, INSERT (CarID, StartDate), UPDATE (Status, EndDate)
    ON auto_workshop_web.repair TO 'aw_web'@'localhost';
GRANT SELECT, INSERT (RepairID, WorkTypeID, MechanicID, ActualPrice), UPDATE (StartDate, EndDate)
    ON auto_workshop_web.repairwork TO 'aw_web'@'localhost';
GRANT SELECT, INSERT ON auto_workshop_web.repairworkpart TO 'aw_web'@'localhost';

GRANT EXECUTE ON PROCEDURE auto_workshop_web.GetCarRepairHistory TO 'aw_web'@'localhost';
GRANT EXECUTE ON PROCEDURE auto_workshop_web.GetRepairWorks TO 'aw_web'@'localhost';
GRANT EXECUTE ON FUNCTION auto_workshop_web.GetRepairTotalCost TO 'aw_web'@'localhost';
