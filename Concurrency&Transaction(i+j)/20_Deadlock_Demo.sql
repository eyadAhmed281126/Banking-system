-- ============================================================
-- 20_Deadlock_Demo.sql          Member 6 | Part (j) | FREEPDB1
-- Deadlock between USER1 and USER2 on Transactions and Branches.
-- Two separate worksheets (USER1 and USER2).
-- Select ONE statement at a time, in the exact order of the steps.
-- Never COMMIT in this demo.
-- Rows used: last TransactionID, and BranchID 1.
-- ============================================================

-- ---------- STEP 0: clean start ----------
-- Connection: USER1, then USER2
ROLLBACK;

-- ---------- STEP 1: Session A ----------
-- Connection: USER1   (locks the Transactions row)
SHOW USER;
UPDATE Transactions
SET    Amount = Amount + 1
WHERE  TransactionID = (SELECT MAX(TransactionID) FROM Transactions);
-- Expected: 1 row updated.

-- ---------- STEP 2: Session B ----------
-- Connection: USER2   (locks the Branches row)
SHOW USER;
UPDATE USER1.Branches
SET    ServiceFee = ServiceFee + 1
WHERE  BranchID = 1;
-- Expected: 1 row updated.

-- ---------- STEP 3: Session A ----------
-- Connection: USER1   (requests the Branches row held by USER2)
UPDATE Branches
SET    ServiceFee = ServiceFee + 1
WHERE  BranchID = 1;
-- This statement waits. Leave it running.

-- ---------- STEP 4: Session B ----------
-- Connection: USER2   (requests the Transactions row held by USER1)
UPDATE USER1.Transactions
SET    Amount = Amount + 1
WHERE  TransactionID = (SELECT MAX(TransactionID) FROM USER1.Transactions);
-- After a few seconds one session receives:
--   ORA-00060: deadlock detected while waiting for resource
-- Oracle rolls back only the failed STATEMENT, not the whole transaction.

-- ---------- STEP 5: Session A ----------
-- Connection: USER1   (the earlier UPDATE and its log row still exist)
SELECT * FROM Transactions_LOG;

-- ---------- STEP 6: Session A ----------
-- Connection: USER1
ROLLBACK;

-- ---------- STEP 7: Session B ----------
-- Connection: USER2
ROLLBACK;

-- ---------- STEP 8: verify ----------
-- Connection: USER1   (data restored, log empty)
SELECT TransactionID, Amount
FROM   Transactions
WHERE  TransactionID = (SELECT MAX(TransactionID) FROM Transactions);
SELECT BranchID, ServiceFee FROM Branches WHERE BranchID = 1;
SELECT * FROM Transactions_LOG;
