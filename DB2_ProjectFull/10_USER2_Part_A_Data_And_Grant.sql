-- Part A - USER2 Operations
-- Purpose: Access USER1 tables and grant privileges to USER3
-- Connection: BANKING_USER2 (USER2)

-- Verify Current User
SHOW USER;

-- Check Branches and Customers
SELECT *
FROM USER1.Branches
ORDER BY BranchID;

SELECT *
FROM USER1.Customers
ORDER BY CustomerID;

-- Sequence Test
-- DO NOT RUN AGAIN

SELECT USER1.transactions_seq.NEXTVAL
FROM DUAL;

-- Insert Five Transactions
-- DO NOT RUN AGAIN

INSERT INTO USER1.Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES
(USER1.transactions_seq.NEXTVAL, 1, 1, SYSDATE, 500, 'WITHDRAWAL');

INSERT INTO USER1.Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES
(USER1.transactions_seq.NEXTVAL, 2, 2, SYSDATE, 1000, 'TRANSFER');

INSERT INTO USER1.Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES
(USER1.transactions_seq.NEXTVAL, 3, 3, SYSDATE, 500, 'WITHDRAWAL');

INSERT INTO USER1.Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES
(USER1.transactions_seq.NEXTVAL, 4, 4, SYSDATE, 1000, 'DEPOSIT');

INSERT INTO USER1.Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES
(USER1.transactions_seq.NEXTVAL, 5, 5, SYSDATE, 2500, 'DEPOSIT');

COMMIT;


-- Grant Privileges to USER3
-- DO NOT RUN AGAIN

GRANT CREATE SESSION TO USER3;

GRANT SELECT ON USER1.Branches TO USER3;

-- Verify USER2 Transactions
SELECT
    TransactionID,
    BranchID,
    CustomerID,
    TransDate,
    Amount,
    TransactionType
FROM USER1.Transactions
WHERE TransactionID BETWEEN 10 AND 14
ORDER BY TransactionID;

-- Verify USER3 Object Privileges
SELECT
    GRANTEE,
    TABLE_NAME,
    PRIVILEGE,
    GRANTABLE
FROM USER_TAB_PRIVS_MADE
WHERE GRANTEE = 'USER3'
  AND TABLE_NAME = 'BRANCHES';

-- Verify USER2 System Privileges
SELECT
    USERNAME,
    PRIVILEGE,
    ADMIN_OPTION
FROM USER_SYS_PRIVS
ORDER BY PRIVILEGE;