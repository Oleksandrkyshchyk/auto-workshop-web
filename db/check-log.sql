SELECT l.LogID, l.RepairID, l.RepairWorkID, l.OperationType,
       l.StartDate, l.EndDate, l.ActualPrice, l.OperationTime
FROM auto_workshop_web.repairwork_log AS l
WHERE l.RepairID = 11 OR l.RepairWorkID = 26
ORDER BY l.LogID;

-- Біти позначають наявність дат початку й завершення роботи відповідно.
SELECT COUNT(*) AS events,
       GROUP_CONCAT(l.OperationType ORDER BY l.LogID) AS operations,
       IF(COUNT(*) = 3
          AND GROUP_CONCAT(l.OperationType ORDER BY l.LogID) = 'INSERT,UPDATE,UPDATE'
          AND GROUP_CONCAT(CONCAT(l.StartDate IS NOT NULL, l.EndDate IS NOT NULL)
                           ORDER BY l.LogID) = '00,10,11'
          AND SUM(l.RepairID = w.RepairID AND l.RepairWorkID = w.RepairWorkID
                  AND l.WorkTypeID = w.WorkTypeID AND l.MechanicID = w.MechanicID
                  AND l.ActualPrice = w.ActualPrice
                  AND (l.StartDate IS NULL OR l.StartDate = w.StartDate)
                  AND (l.EndDate IS NULL OR l.EndDate = w.EndDate)
                  AND r.Status = 'Завершено' AND r.EndDate >= w.EndDate) = 3,
          'OK', 'DIFF') AS log_check
FROM auto_workshop_web.repairwork_log AS l
JOIN auto_workshop_web.repairwork AS w ON w.RepairWorkID = 26 AND w.RepairID = 11
JOIN auto_workshop_web.repair AS r ON r.RepairID = w.RepairID
WHERE l.RepairID = 11 OR l.RepairWorkID = 26;
