-- ============================================================
-- 19_Blocking_Demo.sql          Member 6 | Part (i) | FREEPDB1
-- Blocking between USER1 and USER2, observed from MANAGER_USER.
-- Three separate worksheets, one per user.
-- Select ONE step at a time and press F5. Do not run the whole file.
-- The audit trigger TRG_TRANSACTIONS_LOG must already exist.
-- ============================================================

-- ---------- STEP 0: clean start ----------
-- Connection: USER1, then USER2
ROLLBACK;

-- ---------- STEP 1: Session A ----------
-- Connection: USER1   (updates one row, NO COMMIT)
SHOW USER;
UPDATE Transactions
SET    Amount = Amount + 10
WHERE  TransactionID = (SELECT MIN(TransactionID) FROM Transactions);
-- Expected: 1 row updated.

-- ---------- STEP 2: Session A ----------
-- Connection: USER1   (the trigger logged the UPDATE)
SELECT * FROM Transactions_LOG;
-- Expected: one row with ActionType = UPDATE.

-- ---------- STEP 3: Session B ----------
-- Connection: USER2   (same row: the statement WAITS)
SHOW USER;
UPDATE USER1.Transactions
SET    Amount = Amount + 5
WHERE  TransactionID = (SELECT MIN(TransactionID) FROM USER1.Transactions);
-- Expected: the statement keeps running.

-- ---------- STEP 4: Session C ----------
-- Connection: MANAGER_USER
-- While Session B is waiting, run Query 2 of 21_V_SESSION_Monitoring.sql.
-- Expected: USER2 = WAITER (enq: TX - row lock contention),
--           USER1 = BLOCKER.

-- ---------- STEP 5: Session A ----------
-- Connection: USER1   (release the lock)
SELECT * FROM Transactions_LOG;
ROLLBACK;
-- Session B now completes: 1 row updated.

-- ---------- STEP 6: Session B ----------
-- Connection: USER2   (restore the data)
ROLLBACK;

-- ---------- STEP 7: verify ----------
-- Connection: USER1   (the rolled-back log rows are gone)
SELECT * FROM Transactions_LOG;
-- Expected: no rows selected.
