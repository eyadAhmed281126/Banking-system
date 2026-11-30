SET SERVEROUTPUT ON SIZE UNLIMITED
SHOW USER;

DECLARE
    c_branch CONSTANT NUMBER := 1;
    c_cust   CONSTANT NUMBER := 1;
    c_cust_b CONSTANT NUMBER := 3;
    v_limit     NUMBER;
    v_remaining NUMBER;
    v_half      NUMBER;

    FUNCTION outgoing_today (p_cust NUMBER) RETURN NUMBER IS
        v_sum NUMBER;
    BEGIN
        SELECT NVL(SUM(Amount), 0) INTO v_sum
        FROM   Transactions
        WHERE  CustomerID = p_cust
        AND    TransactionType IN ('WITHDRAWAL', 'TRANSFER')
        AND    TRUNC(TransDate) = TRUNC(SYSDATE);
        RETURN v_sum;
    END;

    PROCEDURE run_case (p_label VARCHAR2, p_cust NUMBER,
                        p_type VARCHAR2, p_amount NUMBER) IS
    BEGIN
        register_transaction(c_branch, p_cust, p_type, p_amount);
        DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 46) || '-> SUCCESS  (' ||
            p_type || ' ' || p_amount || ', outgoing today now = ' ||
            outgoing_today(p_cust) || ')');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 46) || '-> FAILED   ' ||
                SQLCODE || ' ' || SUBSTR(SQLERRM, 1, 200));
    END;
BEGIN
    SELECT DailyLimit INTO v_limit FROM Customers WHERE CustomerID = c_cust;
    v_remaining := v_limit - outgoing_today(c_cust);
    v_half      := ROUND(v_remaining / 2, 2);

    DBMS_OUTPUT.PUT_LINE('Customer ' || c_cust || ': limit=' || v_limit ||
        ', outgoing today=' || outgoing_today(c_cust) ||
        ', remaining=' || v_remaining);
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    run_case('1. DEPOSIT far above the limit (no limit)', c_cust, 'DEPOSIT', v_limit * 10);
    run_case('2. WITHDRAWAL = half of remaining',        c_cust, 'WITHDRAWAL', v_half);
    run_case('3. TRANSFER = exactly the remaining (=limit)', c_cust, 'TRANSFER', v_remaining - v_half);
    run_case('4. WITHDRAWAL 0.01 over the limit',        c_cust, 'WITHDRAWAL', 0.01);
    run_case('5. TRANSFER 100 over the limit',           c_cust, 'TRANSFER', 100);
    run_case('6. DEPOSIT after limit reached',           c_cust, 'DEPOSIT', 500);
    run_case('7. Cust 3 WITHDRAWAL limit + 0.01',        c_cust_b, 'WITHDRAWAL', 3000.01);
    run_case('8. Invalid type PAYMENT',                  c_cust, 'PAYMENT', 100);
    run_case('9. Negative amount',                       c_cust, 'DEPOSIT', -50);
    run_case('10. Customer 999 does not exist',          999,    'DEPOSIT', 100);
END;
/

SELECT TransactionID, BranchID, CustomerID, TRUNC(TransDate) AS TransDay,
       TransactionType, Amount
FROM   Transactions
WHERE  CustomerID = 1
AND    TRUNC(TransDate) = TRUNC(SYSDATE)
ORDER  BY TransactionID;

SELECT LogID, TransactionID, ActionType, ActionTime
FROM   Transactions_LOG
ORDER  BY LogID DESC
FETCH FIRST 10 ROWS ONLY;

ROLLBACK;
