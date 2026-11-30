SHOW USER;

CREATE OR REPLACE PROCEDURE register_transaction (
    p_branch_id   IN NUMBER,
    p_customer_id IN NUMBER,
    p_type        IN VARCHAR2,
    p_amount      IN NUMBER
)
IS
    v_type           VARCHAR2(20) := UPPER(TRIM(p_type));
    v_daily_limit    Customers.DailyLimit%TYPE;
    v_outgoing_today NUMBER;
    v_new_total      NUMBER;
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Amount must be greater than zero.');
    END IF;

    IF v_type IS NULL OR v_type NOT IN ('DEPOSIT', 'WITHDRAWAL', 'TRANSFER') THEN
        RAISE_APPLICATION_ERROR(-20003,
            'Invalid transaction type. Use DEPOSIT, WITHDRAWAL or TRANSFER.');
    END IF;

    BEGIN
        SELECT DailyLimit
        INTO   v_daily_limit
        FROM   Customers
        WHERE  CustomerID = p_customer_id
        FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20002,
                'Customer ' || p_customer_id || ' does not exist.');
    END;

    IF v_type IN ('WITHDRAWAL', 'TRANSFER') THEN
        SELECT NVL(SUM(Amount), 0)
        INTO   v_outgoing_today
        FROM   Transactions
        WHERE  CustomerID = p_customer_id
        AND    TransactionType IN ('WITHDRAWAL', 'TRANSFER')
        AND    TRUNC(TransDate) = TRUNC(SYSDATE);

        v_new_total := v_outgoing_today + p_amount;

        IF v_new_total > v_daily_limit THEN
            RAISE_APPLICATION_ERROR(-20001,
                'Daily limit exceeded for customer ' || p_customer_id ||
                ': already used ' || TO_CHAR(v_outgoing_today, 'FM999999990.00') ||
                ' + requested ' || TO_CHAR(p_amount, 'FM999999990.00') ||
                ' = ' || TO_CHAR(v_new_total, 'FM999999990.00') ||
                ' > limit ' || TO_CHAR(v_daily_limit, 'FM999999990.00') || '.');
        END IF;
    END IF;

    INSERT INTO Transactions
        (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
    VALUES
        (transactions_seq.NEXTVAL, p_branch_id, p_customer_id, SYSDATE, p_amount, v_type);
END register_transaction;
/

SHOW ERRORS PROCEDURE register_transaction;

GRANT EXECUTE ON register_transaction TO USER2;
