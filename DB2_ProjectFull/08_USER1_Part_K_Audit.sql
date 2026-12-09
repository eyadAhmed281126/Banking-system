-- Part K - Audit Trigger
-- Purpose: Log INSERT and UPDATE operations on Transactions
-- Connection: BANKING_SYSTEM (USER1)

-- Verify Current User
SHOW USER;

-- Create Audit Trigger
-- DO NOT RUN AGAIN

CREATE OR REPLACE TRIGGER trg_transactions_log
AFTER INSERT OR UPDATE ON Transactions
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO Transactions_LOG(
            LogID,
            TransactionID,
            ActionType,
            ActionTime
        )
        VALUES(
            transactions_log_seq.NEXTVAL,
            :NEW.TransactionID,
            'INSERT',
            SYSTIMESTAMP
        );

    ELSIF UPDATING THEN
        INSERT INTO Transactions_LOG(
            LogID,
            TransactionID,
            ActionType,
            ActionTime
        )
        VALUES(
            transactions_log_seq.NEXTVAL,
            :NEW.TransactionID,
            'UPDATE',
            SYSTIMESTAMP
        );
    END IF;
END;
/

-- Verify Trigger Status
SELECT
    TRIGGER_NAME,
    TABLE_NAME,
    STATUS,
    TRIGGERING_EVENT
FROM USER_TRIGGERS
WHERE TRIGGER_NAME = 'TRG_TRANSACTIONS_LOG';

-- Display Audit Log
SELECT
    LogID,
    TransactionID,
    ActionType,
    ActionTime
FROM Transactions_LOG
ORDER BY LogID;

-- Count Audit Operations
SELECT
    ActionType,
    COUNT(*) AS TotalOperations
FROM Transactions_LOG
GROUP BY ActionType
ORDER BY ActionType;

-- Verify Trigger Object
SELECT
    OBJECT_NAME,
    STATUS
FROM USER_OBJECTS
WHERE OBJECT_TYPE = 'TRIGGER'
  AND OBJECT_NAME = 'TRG_TRANSACTIONS_LOG';