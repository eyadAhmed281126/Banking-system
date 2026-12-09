-- Part J - Deadlock Monitoring
-- Purpose: Verify sessions and confirm rollback
-- Connection: SYS_ADMIN (SYS AS SYSDBA)

-- Verify Connection
SHOW USER;

-- Verify Container
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS CONTAINER_NAME
FROM DUAL;

-- Check USER1 and USER2 Sessions
SELECT
    SID,
    SERIAL#,
    USERNAME,
    BLOCKING_SESSION,
    EVENT,
    SECONDS_IN_WAIT
FROM V$SESSION
WHERE USERNAME IN ('USER1', 'USER2')
ORDER BY USERNAME;

-- Check Current Blocking Sessions
SELECT
    SID,
    SERIAL#,
    USERNAME,
    BLOCKING_SESSION,
    EVENT
FROM V$SESSION
WHERE BLOCKING_SESSION IS NOT NULL;

-- Verify Transaction Amount
SELECT TransactionID, Amount
FROM USER1.Transactions
WHERE TransactionID = 1;

-- Verify Branch Service Fee
SELECT BranchID, BranchName, ServiceFee
FROM USER1.Branches
WHERE BranchID = 1;
