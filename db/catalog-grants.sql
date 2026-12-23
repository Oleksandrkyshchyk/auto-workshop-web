GRANT SELECT (Address, Phone),
      INSERT (LastName, FirstName, MiddleName, Address, Phone),
      UPDATE (LastName, FirstName, MiddleName, Address, Phone)
    ON auto_workshop_web.client TO 'aw_web'@'localhost';

GRANT INSERT (Brand, RegistrationNumber, ManufactureYear, ClientID),
      UPDATE (Brand, RegistrationNumber, ManufactureYear)
    ON auto_workshop_web.car TO 'aw_web'@'localhost';

GRANT INSERT (Name, BasePrice, StandardDuration), UPDATE (Name, BasePrice, StandardDuration)
    ON auto_workshop_web.worktype TO 'aw_web'@'localhost';

GRANT UPDATE (LastName, FirstName, MiddleName)
    ON auto_workshop_web.mechanic TO 'aw_web'@'localhost';

GRANT INSERT (Name, SupplierID), UPDATE (Name, SupplierID)
    ON auto_workshop_web.sparepart TO 'aw_web'@'localhost';

GRANT SELECT (Phone), INSERT (Name, Phone), UPDATE (Name, Phone)
    ON auto_workshop_web.supplier TO 'aw_web'@'localhost';
