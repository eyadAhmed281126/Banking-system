-- Part J - Deadlock Demonstration
-- Purpose: Lock Branch first, then attempt to lock Transaction
-- Connection: BANKING_USER2 (USER2)

-- Verify Connection
SHOW USER;

-- Lock Branch ID 1
-- DO NOT RUN AGAIN

UPDATE USER1.Branches
SET ServiceFee = ServiceFee + 1
WHERE BranchID = 1;

-- Attempt to Lock Transaction ID 1
-- Run after USER1 attempts to update Branch ID 1.

UPDATE USER1.Transactions
SET Amount = Amount + 20
WHERE TransactionID = 1;

-- Release USER2 Locks after capturing deadlock result.
ROLLBACK;
