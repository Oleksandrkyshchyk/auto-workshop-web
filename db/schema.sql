-- Таблиці створюються в порядку залежностей у новій auto_workshop_web.
CREATE TABLE `client` (
  `ClientID` int unsigned NOT NULL AUTO_INCREMENT,
  `LastName` varchar(50) NOT NULL,
  `FirstName` varchar(50) NOT NULL,
  `MiddleName` varchar(50) DEFAULT NULL,
  `Address` varchar(255) NOT NULL,
  `Phone` varchar(20) NOT NULL,
  PRIMARY KEY (`ClientID`),
  KEY `idx_client_lastname` (`LastName`),
  CONSTRAINT `chk_client_address` CHECK ((char_length(trim(`Address`)) > 0)),
  CONSTRAINT `chk_client_firstname` CHECK ((char_length(trim(`FirstName`)) > 0)),
  CONSTRAINT `chk_client_lastname` CHECK ((char_length(trim(`LastName`)) > 0)),
  CONSTRAINT `chk_client_phone` CHECK ((char_length(trim(`Phone`)) > 0))
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `car` (
  `CarID` int unsigned NOT NULL AUTO_INCREMENT,
  `Brand` varchar(50) NOT NULL,
  `RegistrationNumber` varchar(20) NOT NULL,
  `ManufactureYear` smallint unsigned NOT NULL,
  `ClientID` int unsigned NOT NULL,
  PRIMARY KEY (`CarID`),
  UNIQUE KEY `RegistrationNumber` (`RegistrationNumber`),
  KEY `fk_car_client` (`ClientID`),
  CONSTRAINT `fk_car_client` FOREIGN KEY (`ClientID`) REFERENCES `client` (`ClientID`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `chk_car_brand` CHECK ((char_length(trim(`Brand`)) > 0)),
  CONSTRAINT `chk_car_registration` CHECK ((char_length(trim(`RegistrationNumber`)) > 0)),
  CONSTRAINT `chk_car_year` CHECK ((`ManufactureYear` >= 1886))
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `mechanic` (
  `MechanicID` int unsigned NOT NULL AUTO_INCREMENT,
  `LastName` varchar(50) NOT NULL,
  `FirstName` varchar(50) NOT NULL,
  `MiddleName` varchar(50) DEFAULT NULL,
  PRIMARY KEY (`MechanicID`),
  CONSTRAINT `chk_mechanic_firstname` CHECK ((char_length(trim(`FirstName`)) > 0)),
  CONSTRAINT `chk_mechanic_lastname` CHECK ((char_length(trim(`LastName`)) > 0))
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `supplier` (
  `SupplierID` int unsigned NOT NULL AUTO_INCREMENT,
  `Name` varchar(100) NOT NULL,
  `Phone` varchar(20) NOT NULL,
  PRIMARY KEY (`SupplierID`),
  CONSTRAINT `chk_supplier_name` CHECK ((char_length(trim(`Name`)) > 0)),
  CONSTRAINT `chk_supplier_phone` CHECK ((char_length(trim(`Phone`)) > 0))
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `sparepart` (
  `SparePartID` int unsigned NOT NULL AUTO_INCREMENT,
  `Name` varchar(100) NOT NULL,
  `SupplierID` int unsigned NOT NULL,
  PRIMARY KEY (`SparePartID`),
  KEY `fk_sparepart_supplier` (`SupplierID`),
  CONSTRAINT `fk_sparepart_supplier` FOREIGN KEY (`SupplierID`) REFERENCES `supplier` (`SupplierID`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `chk_sparepart_name` CHECK ((char_length(trim(`Name`)) > 0))
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `worktype` (
  `WorkTypeID` int unsigned NOT NULL AUTO_INCREMENT,
  `Name` varchar(100) NOT NULL,
  `BasePrice` decimal(10,2) NOT NULL,
  `StandardDuration` decimal(6,2) NOT NULL,
  PRIMARY KEY (`WorkTypeID`),
  CONSTRAINT `chk_worktype_duration` CHECK ((`StandardDuration` > 0)),
  CONSTRAINT `chk_worktype_name` CHECK ((char_length(trim(`Name`)) > 0)),
  CONSTRAINT `chk_worktype_price` CHECK ((`BasePrice` >= 0))
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `repair` (
  `RepairID` int unsigned NOT NULL AUTO_INCREMENT,
  `StartDate` date NOT NULL,
  `EndDate` date DEFAULT NULL,
  `Status` enum('Прийнято','У ремонті','Завершено') NOT NULL DEFAULT 'Прийнято',
  `CarID` int unsigned NOT NULL,
  PRIMARY KEY (`RepairID`),
  KEY `fk_repair_car` (`CarID`),
  KEY `idx_repair_status_startdate` (`Status`,`StartDate`),
  CONSTRAINT `fk_repair_car` FOREIGN KEY (`CarID`) REFERENCES `car` (`CarID`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `chk_repair_dates` CHECK (((`EndDate` is null) or (`EndDate` >= `StartDate`))),
  CONSTRAINT `chk_repair_status` CHECK (((`Status` <> _utf8mb4'Завершено') or (`EndDate` is not null)))
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `repairwork` (
  `RepairWorkID` int unsigned NOT NULL AUTO_INCREMENT,
  `StartDate` date DEFAULT NULL,
  `EndDate` date DEFAULT NULL,
  `ActualPrice` decimal(10,2) NOT NULL,
  `RepairID` int unsigned NOT NULL,
  `WorkTypeID` int unsigned NOT NULL,
  `MechanicID` int unsigned NOT NULL,
  PRIMARY KEY (`RepairWorkID`),
  KEY `fk_repairwork_repair` (`RepairID`),
  KEY `fk_repairwork_worktype` (`WorkTypeID`),
  KEY `fk_repairwork_mechanic` (`MechanicID`),
  CONSTRAINT `fk_repairwork_mechanic` FOREIGN KEY (`MechanicID`) REFERENCES `mechanic` (`MechanicID`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `fk_repairwork_repair` FOREIGN KEY (`RepairID`) REFERENCES `repair` (`RepairID`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `fk_repairwork_worktype` FOREIGN KEY (`WorkTypeID`) REFERENCES `worktype` (`WorkTypeID`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `chk_repairwork_dates` CHECK (((`EndDate` is null) or ((`StartDate` is not null) and (`EndDate` >= `StartDate`)))),
  CONSTRAINT `chk_repairwork_price` CHECK ((`ActualPrice` >= 0))
) ENGINE=InnoDB AUTO_INCREMENT=26 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `repairworkpart` (
  `RepairWorkID` int unsigned NOT NULL,
  `SparePartID` int unsigned NOT NULL,
  PRIMARY KEY (`RepairWorkID`,`SparePartID`),
  KEY `fk_repairworkpart_sparepart` (`SparePartID`),
  CONSTRAINT `fk_repairworkpart_repairwork` FOREIGN KEY (`RepairWorkID`) REFERENCES `repairwork` (`RepairWorkID`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `fk_repairworkpart_sparepart` FOREIGN KEY (`SparePartID`) REFERENCES `sparepart` (`SparePartID`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `repairwork_log` (
  `LogID` int unsigned NOT NULL AUTO_INCREMENT,
  `RepairWorkID` int unsigned NOT NULL,
  `RepairID` int unsigned NOT NULL,
  `WorkTypeID` int unsigned NOT NULL,
  `MechanicID` int unsigned NOT NULL,
  `StartDate` date DEFAULT NULL,
  `EndDate` date DEFAULT NULL,
  `ActualPrice` decimal(10,2) NOT NULL,
  `OperationType` enum('INSERT','UPDATE','DELETE') NOT NULL,
  `OperationTime` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`LogID`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `repair_partitioned` (
  `RepairID` int unsigned NOT NULL,
  `StartDate` date NOT NULL,
  `EndDate` date DEFAULT NULL,
  `Status` enum('Прийнято','У ремонті','Завершено') NOT NULL DEFAULT 'Прийнято',
  `CarID` int unsigned NOT NULL,
  PRIMARY KEY (`RepairID`,`StartDate`),
  CONSTRAINT `chk_repair_partitioned_dates` CHECK (((`EndDate` is null) or (`EndDate` >= `StartDate`))),
  CONSTRAINT `chk_repair_partitioned_status` CHECK (((`Status` <> _utf8mb4'Завершено') or (`EndDate` is not null)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
PARTITION BY RANGE  COLUMNS(StartDate)
(PARTITION p_before_december VALUES LESS THAN ('2026-12-01') ENGINE = InnoDB,
 PARTITION p_first_half VALUES LESS THAN ('2026-12-16') ENGINE = InnoDB,
 PARTITION p_second_half VALUES LESS THAN ('2027-01-01') ENGINE = InnoDB,
 PARTITION p_future VALUES LESS THAN (MAXVALUE) ENGINE = InnoDB);

CREATE TABLE `client_phone_encrypted` (
  `DemoID` int unsigned NOT NULL AUTO_INCREMENT,
  `EncryptedPhone` varbinary(128) NOT NULL,
  `InitializationVector` binary(16) NOT NULL,
  PRIMARY KEY (`DemoID`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE web_user (
  UserID INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  Login VARCHAR(64) NOT NULL UNIQUE,
  PasswordHash VARCHAR(180) CHARACTER SET ascii NOT NULL,
  Role ENUM('admin','mechanic') NOT NULL,
  MechanicID INT UNSIGNED NULL UNIQUE,
  CONSTRAINT fk_web_user_mechanic FOREIGN KEY (MechanicID) REFERENCES mechanic (MechanicID),
  CONSTRAINT chk_web_user_role CHECK (
    (Role = 'admin' AND MechanicID IS NULL) OR
    (Role = 'mechanic' AND MechanicID IS NOT NULL)
  )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
