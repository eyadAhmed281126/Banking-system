-- Part I - Transaction Blocking
-- Purpose: Attempt to update a row locked by USER1
-- Connection: BANKING_USER2 (USER2)

-- Verify Current User
SHOW USER;

-- Read Target Transaction
SELECT
    TransactionID,
    Amount
FROM USER1.Transactions
WHERE TransactionID = 1;

-- Conflicting Update
-- DO NOT RUN AGAIN

UPDATE USER1.Transactions
SET Amount = Amount + 200
WHERE TransactionID = 1;

-- Execute after USER1 commits and the UPDATE completes.
ROLLBACK;
