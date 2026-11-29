-- ============================================
-- Part (d): Functions (run as USER1)
-- ============================================

CREATE OR REPLACE FUNCTION fn_avg_transaction_by_city (
    p_city IN VARCHAR2
) RETURN NUMBER
IS
    v_avg NUMBER;
BEGIN
    SELECT NVL(AVG(t.Amount), 0)
    INTO   v_avg
    FROM   Transactions t
           JOIN Branches b ON b.BranchID = t.BranchID
    WHERE  UPPER(b.City) = UPPER(p_city);
    RETURN v_avg;
END fn_avg_transaction_by_city;
/

CREATE OR REPLACE FUNCTION fn_customer_total_amount (
    p_customer_id IN NUMBER
) RETURN NUMBER
IS
    v_total NUMBER;
BEGIN
    SELECT NVL(SUM(Amount), 0)
    INTO   v_total
    FROM   Transactions
    WHERE  CustomerID = p_customer_id;
    RETURN v_total;
END fn_customer_total_amount;
/

CREATE OR REPLACE FUNCTION fn_top_customer
RETURN VARCHAR2
IS
    v_name Customers.Name%TYPE;
BEGIN
    SELECT Name
    INTO   v_name
    FROM  (SELECT c.Name
           FROM   Customers c
                  JOIN Transactions t ON t.CustomerID = c.CustomerID
           GROUP BY c.CustomerID, c.Name
           ORDER BY SUM(t.Amount) DESC, c.CustomerID ASC)
    WHERE  ROWNUM = 1;
    RETURN v_name;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
END fn_top_customer;
/

-- ============================================
-- Testing the functions
-- ============================================
PROMPT === Function 1: Average by city ===
SELECT fn_avg_transaction_by_city('Cairo')    AS avg_cairo FROM dual;
SELECT fn_avg_transaction_by_city('Atlantis') AS avg_none  FROM dual;

PROMPT === Function 2: Customer total ===
SELECT fn_customer_total_amount(1)   AS total_cust1 FROM dual;
SELECT fn_customer_total_amount(999) AS total_none  FROM dual;

PROMPT === Function 3: Top customer ===
SELECT fn_top_customer AS top_customer FROM dual;