-- Part (f): Reporting Block
-- Project: Banking System
-- Owner: USER1

-- Required tables:
-- TRANSACTIONS
-- CUSTOMERS
-- BRANCHES

SET SERVEROUTPUT ON;
BEGIN
    FOR rec IN (
        SELECT
            C.Name AS Customer_Name,
            B.BranchName AS Branch_Name,
            B.City,
            T.TransDate,
            T.TransactionType,
            T.Amount
        FROM Transactions T
        JOIN Customers C
            ON T.CustomerID = C.CustomerID
        JOIN Branches B
            ON T.BranchID = B.BranchID
        ORDER BY T.TransactionID
    )

    LOOP
        DBMS_OUTPUT.PUT_LINE(
            'Customer: ' || rec.Customer_Name ||
            ' | Branch: ' || rec.Branch_Name ||
            ' | City: ' || rec.City ||
            ' | Date: ' || TO_CHAR(rec.TransDate, 'DD-MM-YYYY') ||
            ' | Amount: ' || TO_CHAR(rec.Amount, 'FM999999990.00')
        );

        IF rec.TransactionType = 'DEPOSIT' THEN
            DBMS_OUTPUT.PUT_LINE('Type: Credit');
        ELSIF rec.TransactionType = 'WITHDRAWAL' THEN
            DBMS_OUTPUT.PUT_LINE('Type: Debit');
        ELSIF rec.TransactionType = 'TRANSFER' THEN
            DBMS_OUTPUT.PUT_LINE('Type: Transfer');
        ELSE
            DBMS_OUTPUT.PUT_LINE('Type: Unknown');
        END IF;

        DBMS_OUTPUT.PUT_LINE('----------------------------------');

    END LOOP;

END;
/


