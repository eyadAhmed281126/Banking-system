-- Part I - Transaction Blocking
-- Purpose: Demonstrate row-level locking using USER1
-- Connection: BANKING_SYSTEM (USER1)

-- Verify Current User
SHOW USER;

-- Read Transaction Before Update
SELECT
    TransactionID,
    Amount,
    TransactionType
FROM Transactions
WHERE TransactionID = 1;

-- Update Transaction and Hold Row Lock
-- DO NOT RUN AGAIN

UPDATE Transactions
SET Amount = Amount + 100
WHERE TransactionID = 1;

-- IMPORTANT:
-- Execute COMMIT only after USER2 starts the conflicting UPDATE
-- and the blocking state has been captured.

--COMMIT;

-- Verify Transaction After Commit
SELECT
    TransactionID,
    Amount
FROM Transactions
WHERE TransactionID = 1;