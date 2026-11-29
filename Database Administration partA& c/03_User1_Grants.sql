-- Connection: USER1
SHOW USER;

-- Grant login privilege
GRANT CREATE SESSION TO USER2;

-- Run after Member 2 creates objects
GRANT SELECT ON Branches TO USER2 WITH GRANT OPTION;
GRANT SELECT ON Customers TO USER2;
GRANT SELECT ON Transactions TO USER2;
GRANT SELECT ON Transactions_LOG TO USER2;
GRANT INSERT, UPDATE ON Transactions TO USER2;
GRANT UPDATE ON Branches TO USER2;
GRANT SELECT ON transactions_seq TO USER2;

-- Run after Member 4 creates the procedure
-- GRANT EXECUTE ON REGISTER_TRANSACTION TO USER2;
