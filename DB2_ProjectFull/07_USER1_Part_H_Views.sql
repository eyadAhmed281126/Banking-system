-- Part H - Views
-- Purpose: Create and verify transaction views
-- Connection: BANKING_SYSTEM (USER1)

-- Verify Current User
SHOW USER;

-- Create Detailed Transactions View
-- DO NOT RUN AGAIN

CREATE OR REPLACE VIEW V_TRANSACTIONS_DETAILS AS
SELECT
    t.TransactionID,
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
    ON t.BranchID = b.BranchID;

-- Test Detailed Transactions View
SELECT *
FROM V_TRANSACTIONS_DETAILS
ORDER BY TransactionID;

-- Create Transactions Summary View
-- DO NOT RUN AGAIN

CREATE OR REPLACE VIEW V_TRANSACTIONS_SUMMARY AS
SELECT
    TransactionType,
    COUNT(*) AS TotalTransactions,
    SUM(Amount) AS TotalAmount
FROM Transactions
GROUP BY TransactionType;


-- Test Transactions Summary View
SELECT *
FROM V_TRANSACTIONS_SUMMARY
ORDER BY TransactionType;

-- Verify Views
SELECT OBJECT_NAME, STATUS
FROM USER_OBJECTS
WHERE OBJECT_TYPE = 'VIEW'
  AND OBJECT_NAME IN (
      'V_TRANSACTIONS_DETAILS',
      'V_TRANSACTIONS_SUMMARY'
  )
ORDER BY OBJECT_NAME;