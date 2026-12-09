-- Part F - Cursor FOR LOOP Report
-- Purpose: Display transactions using Cursor FOR LOOP
-- Connection: BANKING_SYSTEM (USER1)

-- Verify Current User
SHOW USER;

-- Display Transactions
SET SERVEROUTPUT ON;

BEGIN
    FOR rec IN (
        SELECT
            c.Name AS CustomerName,
            b.BranchName,
            b.City,
            t.TransDate,
            t.TransactionType,
            t.Amount
        FROM Transactions t
        JOIN Customers c
            ON t.CustomerID = c.CustomerID
        JOIN Branches b
            ON t.BranchID = b.BranchID
        ORDER BY t.TransactionID
    )
    LOOP
        DBMS_OUTPUT.PUT_LINE(
            'Customer: ' || rec.CustomerName ||
            ' | Branch: ' || rec.BranchName ||
            ' | City: ' || rec.City ||
            ' | Date: ' || TO_CHAR(rec.TransDate, 'DD-MON-YYYY') ||
            ' | Type: ' || rec.TransactionType ||
            ' | Amount: ' || rec.Amount
        );

        IF rec.TransactionType = 'DEPOSIT' THEN
            DBMS_OUTPUT.PUT_LINE('Transaction Category: Credit');

        ELSIF rec.TransactionType = 'WITHDRAWAL' THEN
            DBMS_OUTPUT.PUT_LINE('Transaction Category: Debit');

        ELSIF rec.TransactionType = 'TRANSFER' THEN
            DBMS_OUTPUT.PUT_LINE('Transaction Category: Transfer');
        
        ELSE
            DBMS_OUTPUT.PUT_LINE('Transaction Category: Unknown');  
        END IF;

        DBMS_OUTPUT.PUT_LINE('-----------------------------');
    END LOOP;
END;
/