-- Part (k): Audit Trigger
-- Project: Banking System
-- Owner: USER1

-- Required objects:
-- TRANSACTIONS
-- TRANSACTIONS_LOG
-- TRANSACTIONS_LOG_SEQ

CREATE OR REPLACE TRIGGER TRG_TRANSACTIONS_LOG
AFTER INSERT OR UPDATE ON TRANSACTIONS
FOR EACH ROW

DECLARE
    v_action_type VARCHAR2(10);
BEGIN
    IF INSERTING THEN
        v_action_type := 'INSERT';

    ELSIF UPDATING THEN
        v_action_type := 'UPDATE';
    END IF;

    INSERT INTO TRANSACTIONS_LOG (
        LogID,
        TransactionID,
        ActionType
    )
    VALUES (
        TRANSACTIONS_LOG_SEQ.NEXTVAL,
        :NEW.TransactionID,
        v_action_type
    );

END;
/
