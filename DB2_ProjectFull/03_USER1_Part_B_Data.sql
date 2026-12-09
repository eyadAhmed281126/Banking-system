-- Part (B): Initial Data
-- Purpose: Insert branches, customers, and initial transactions.
-- Connection: BANKING_SYSTEM (USER1)

-- 1. Insert branches | DO NOT RUN AGAIN
INSERT INTO Branches
(BranchID, BranchName, City, ServiceFee)
VALUES (branches_seq.NEXTVAL, 'Cairo Main Branch', 'Cairo', 25);

INSERT INTO Branches
(BranchID, BranchName, City, ServiceFee)
VALUES (branches_seq.NEXTVAL, 'Nasr City Branch', 'Cairo', 20);

INSERT INTO Branches
(BranchID, BranchName, City, ServiceFee)
VALUES (branches_seq.NEXTVAL, 'Giza Branch', 'Giza', 15);

INSERT INTO Branches
(BranchID, BranchName, City, ServiceFee)
VALUES (branches_seq.NEXTVAL, 'Alexandria Branch', 'Alexandria', 30);

INSERT INTO Branches
(BranchID, BranchName, City, ServiceFee)
VALUES (branches_seq.NEXTVAL, 'Mansoura Branch', 'Mansoura', 10);

-- 2. Insert customers | DO NOT RUN AGAIN
INSERT INTO Customers
(CustomerID, Name, Phone, DailyLimit)
VALUES (customers_seq.NEXTVAL, 'Ahmed Ali', '01000000001', 5000);

INSERT INTO Customers
(CustomerID, Name, Phone, DailyLimit)
VALUES (customers_seq.NEXTVAL, 'Mona Hassan', '01000000002', 10000);

INSERT INTO Customers
(CustomerID, Name, Phone, DailyLimit)
VALUES (customers_seq.NEXTVAL, 'Omar Mohamed', '01000000003', 3000);

INSERT INTO Customers
(CustomerID, Name, Phone, DailyLimit)
VALUES (customers_seq.NEXTVAL, 'Sara Ibrahim', '01000000004', 8000);

INSERT INTO Customers
(CustomerID, Name, Phone, DailyLimit)
VALUES (customers_seq.NEXTVAL, 'Youssef Adel', '01000000005', 15000);

-- 3. Insert initial transactions | DO NOT RUN AGAIN
INSERT INTO Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (transactions_seq.NEXTVAL, 1, 1, SYSDATE, 12000, 'DEPOSIT');

INSERT INTO Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (transactions_seq.NEXTVAL, 2, 1, SYSDATE, 1500, 'WITHDRAWAL');

INSERT INTO Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (transactions_seq.NEXTVAL, 3, 2, SYSDATE, 3000, 'TRANSFER');

INSERT INTO Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (transactions_seq.NEXTVAL, 4, 3, SYSDATE, 8000, 'DEPOSIT');

INSERT INTO Transactions
(TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (transactions_seq.NEXTVAL, 5, 4, SYSDATE, 2000, 'WITHDRAWAL');

-- 4. Commit initial data | DO NOT RUN AGAIN
COMMIT;

-- 5. Verify branches | SAFE TO RUN
SELECT * FROM Branches ORDER BY BranchID;

-- 6. Verify customers | SAFE TO RUN
SELECT * FROM Customers ORDER BY CustomerID;

-- 7. Verify transactions | SAFE TO RUN
SELECT
    TransactionID, BranchID, CustomerID,
    TransDate, Amount, TransactionType
FROM Transactions
ORDER BY TransactionID;

-- 8. Count records | SAFE TO RUN
SELECT 'BRANCHES' AS TABLE_NAME, COUNT(*) AS TOTAL_RECORDS
FROM Branches
UNION ALL
SELECT 'CUSTOMERS', COUNT(*) FROM Customers
UNION ALL
SELECT 'TRANSACTIONS', COUNT(*) FROM Transactions;