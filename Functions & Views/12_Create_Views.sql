-- ============================================
-- Part (h): Views (run as USER1)
-- ============================================

CREATE OR REPLACE VIEW V_TRANSACTIONS_DETAILS AS
SELECT t.TransactionID,
       t.TransDate,
       t.TransactionType,
       t.Amount,
       c.Name       AS CustomerName,
       b.BranchName AS BranchName,
       b.City       AS City
FROM   Transactions t
       JOIN Customers c ON c.CustomerID = t.CustomerID
       JOIN Branches  b ON b.BranchID   = t.BranchID;

CREATE OR REPLACE VIEW V_TRANSACTIONS_SUMMARY AS
SELECT TransactionType,
       COUNT(*)    AS TransactionCount,
       SUM(Amount) AS TotalAmount
FROM   Transactions
GROUP BY TransactionType;

-- ============================================
-- Testing the views
-- ============================================
PROMPT === View 1: V_TRANSACTIONS_DETAILS ===
SELECT * FROM V_TRANSACTIONS_DETAILS ORDER BY TransactionID;

PROMPT === View 2: V_TRANSACTIONS_SUMMARY ===
SELECT * FROM V_TRANSACTIONS_SUMMARY ORDER BY TransactionType;