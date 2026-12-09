-- Part J - Deadlock Demonstration
-- Purpose: Lock Transaction first, then attempt to lock Branch
-- Connection: BANKING_SYSTEM (USER1)

-- Verify Connection
SHOW USER;

-- Lock Transaction ID 1
-- DO NOT RUN AGAIN

UPDATE Transactions
SET Amount = Amount + 10
WHERE TransactionID = 1;

-- Attempt to Lock Branch ID 1
-- Run after USER2 locks Branch ID 1.

UPDATE Branches
SET ServiceFee = ServiceFee + 1
WHERE BranchID = 1;

-- Release USER1 Locks after capturing deadlock result.
ROLLBACK;
