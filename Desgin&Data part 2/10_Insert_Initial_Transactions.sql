-- Member 2 | USER1 | FREEPDB1
-- Run once after reference data on a fresh schema. IDs below assume fresh sequences.
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 1, 1, SYSDATE, 12000, 'DEPOSIT');
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 2, 1, SYSDATE, 1500, 'WITHDRAWAL');
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 3, 2, SYSDATE, 3000, 'TRANSFER');
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 4, 3, SYSDATE, 8000, 'DEPOSIT');
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 5, 4, SYSDATE, 2000, 'WITHDRAWAL');
COMMIT;
SELECT 'BRANCHES' AS Table_Name, COUNT(*) AS Total_Rows FROM Branches
UNION ALL SELECT 'CUSTOMERS', COUNT(*) FROM Customers
UNION ALL SELECT 'TRANSACTIONS', COUNT(*) FROM Transactions
UNION ALL SELECT 'TRANSACTIONS_LOG', COUNT(*) FROM Transactions_LOG;
SELECT T.TransactionID, C.Name AS CustomerName, B.BranchName, B.City, T.TransDate, T.Amount, T.TransactionType
FROM Transactions T JOIN Customers C ON T.CustomerID = C.CustomerID
JOIN Branches B ON T.BranchID = B.BranchID ORDER BY T.TransactionID;
SELECT sequence_name, increment_by FROM user_sequences ORDER BY sequence_name;
SELECT table_name, constraint_name, constraint_type, status FROM user_constraints
WHERE table_name IN ('BRANCHES','CUSTOMERS','TRANSACTIONS','TRANSACTIONS_LOG') ORDER BY table_name, constraint_type;
-- Optional negative tests: run individually with autocommit off, then ROLLBACK.
-- INSERT INTO Branches VALUES (1, 'Test Branch', 'Cairo', 20); -- ORA-00001
-- INSERT INTO Branches VALUES (999, NULL, 'Cairo', 20); -- ORA-01400
-- INSERT INTO Customers VALUES (999, 'Test Customer', '01000000001', 5000); -- ORA-00001
-- INSERT INTO Branches VALUES (999, 'Test Branch', 'Cairo', -25); -- ORA-02290
-- INSERT INTO Customers VALUES (999, 'Test Customer', '01000000999', -500); -- ORA-02290
-- INSERT INTO Transactions VALUES (999, 1, 1, SYSDATE, -500, 'DEPOSIT'); -- ORA-02290
-- INSERT INTO Transactions VALUES (999, 1, 1, SYSDATE, 500, 'PAYMENT'); -- ORA-02290
-- INSERT INTO Transactions VALUES (999, 999, 1, SYSDATE, 500, 'DEPOSIT'); -- ORA-02291
-- INSERT INTO Transactions VALUES (999, 1, 999, SYSDATE, 500, 'DEPOSIT'); -- ORA-02291
-- INSERT INTO Transactions_LOG VALUES (999, 1, 'DELETE', SYSTIMESTAMP); -- ORA-02290
-- ROLLBACK;
