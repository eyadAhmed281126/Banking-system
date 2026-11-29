-- Connection: USER2
SHOW USER;

-- View tables
SELECT * FROM USER1.Branches;
SELECT * FROM USER1.Customers;
SELECT * FROM USER1.Transactions;

-- Insert five transactions once
INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 1, 1, SYSDATE, 10000, 'DEPOSIT');

INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 2, 2, SYSDATE, 2000, 'WITHDRAWAL');

INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 3, 3, SYSDATE, 1000, 'TRANSFER');

INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 4, 4, SYSDATE, 7000, 'DEPOSIT');

INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 5, 5, SYSDATE, 3000, 'WITHDRAWAL');

COMMIT;

-- Verify transactions
SELECT * FROM USER1.Transactions ORDER BY TransactionID;
SELECT COUNT(*) AS Total_Transactions FROM USER1.Transactions;
