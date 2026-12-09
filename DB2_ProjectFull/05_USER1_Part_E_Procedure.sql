-- Part (E): Stored Procedure
-- Purpose: Register transactions and enforce the daily outgoing limit.
-- Connection: BANKING_SYSTEM (USER1)

-- 1. Verify connection | SAFE TO RUN
SHOW USER;

-- 2. Create REGISTER_TRANSACTION | DO NOT RUN AGAIN
CREATE OR REPLACE PROCEDURE REGISTER_TRANSACTION(
    p_branch_id NUMBER,
    p_customer_id NUMBER,
    p_type VARCHAR2,
    p_amount NUMBER
)
IS
    v_daily_limit NUMBER;
    v_total_outgoing NUMBER;
    v_count NUMBER;
BEGIN
    -- 1. Validate Transaction Type
    IF p_type IS NULL OR
       p_type NOT IN ('DEPOSIT', 'WITHDRAWAL', 'TRANSFER') THEN
        RAISE_APPLICATION_ERROR(-20001, 'Invalid transaction type');
    END IF;

    -- 2. Validate Amount
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Transaction amount must be greater than zero');
    END IF;

    -- 3. Validate Branch
    SELECT COUNT(*)
    INTO v_count
    FROM Branches
    WHERE BranchID = p_branch_id;

    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Branch does not exist');
    END IF;

    -- 4. Validate Customer and Lock Customer Row
    BEGIN
        SELECT DailyLimit
        INTO v_daily_limit
        FROM Customers
        WHERE CustomerID = p_customer_id
        FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20004, 'Customer does not exist');
    END;

    -- 5. Validate Daily Limit
    IF p_type IN ('WITHDRAWAL', 'TRANSFER') THEN

        SELECT NVL(SUM(Amount), 0)
        INTO v_total_outgoing
        FROM Transactions
        WHERE CustomerID = p_customer_id
          AND TRUNC(TransDate) = TRUNC(SYSDATE)
          AND TransactionType IN ('WITHDRAWAL', 'TRANSFER');

        IF v_total_outgoing + p_amount > v_daily_limit THEN
            RAISE_APPLICATION_ERROR(-20005, 'Daily transaction limit exceeded');
        END IF;

    END IF;

    -- Insert Transaction
    INSERT INTO Transactions (
        TransactionID,
        BranchID,
        CustomerID,
        TransDate,
        Amount,
        TransactionType
    )
    VALUES (
        transactions_seq.NEXTVAL,
        p_branch_id,
        p_customer_id,
        SYSDATE,
        p_amount,
        p_type
    );

END;
/

-- 3. Successful WITHDRAWAL test | DO NOT RUN AGAIN

BEGIN
    REGISTER_TRANSACTION(3, 3, 'WITHDRAWAL', 500);
    COMMIT;
END;
/


-- 4. Daily limit failure test | DO NOT RUN AGAIN

BEGIN
    REGISTER_TRANSACTION(3, 3, 'WITHDRAWAL', 2500);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
        ROLLBACK;
END;
/


-- 5. DEPOSIT above daily limit test | DO NOT RUN AGAIN

BEGIN
    REGISTER_TRANSACTION(3, 3, 'DEPOSIT', 4000);
    COMMIT;
END;
/


-- 6. Verify DEPOSIT test | SAFE TO RUN
SELECT TransactionID, CustomerID, Amount, TransactionType
FROM Transactions
WHERE CustomerID = 3
  AND TransactionType = 'DEPOSIT'
ORDER BY TransactionID DESC;

-- 7. Verify procedure | SAFE TO RUN
SELECT OBJECT_NAME, STATUS
FROM USER_OBJECTS
WHERE OBJECT_TYPE = 'PROCEDURE'
  AND OBJECT_NAME = 'REGISTER_TRANSACTION';

-- 8. Verify procedure parameters | SAFE TO RUN
SELECT
    OBJECT_NAME, ARGUMENT_NAME, POSITION, DATA_TYPE, IN_OUT
FROM USER_ARGUMENTS
WHERE OBJECT_NAME = 'REGISTER_TRANSACTION'
ORDER BY SEQUENCE;

-- 9. Verify transactions | SAFE TO RUN
SELECT
    TransactionID, BranchID, CustomerID,
    Amount, TransactionType
FROM Transactions
ORDER BY TransactionID;

SET SERVEROUTPUT ON;

-- Test 1: Invalid Transaction Type
BEGIN
    REGISTER_TRANSACTION(1, 3, 'INVALID', 100);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
        ROLLBACK;
END;
/

-- Test 2: Invalid Amount
BEGIN
    REGISTER_TRANSACTION(1, 3, 'DEPOSIT', 0);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
        ROLLBACK;
END;
/

-- Test 3: Non-existing Branch
BEGIN
    REGISTER_TRANSACTION(999999, 3, 'DEPOSIT', 100);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
        ROLLBACK;
END;
/

-- Test 4: Non-existing Customer
BEGIN
    REGISTER_TRANSACTION(1, 999999, 'DEPOSIT', 100);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
        ROLLBACK;
END;
/

SET SERVEROUTPUT ON;

--- Test 5: Daily Limit Exceeded

BEGIN
    REGISTER_TRANSACTION(1, 3, 'WITHDRAWAL', 2500);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
        ROLLBACK;
END;
/
