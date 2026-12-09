-- Part (D): User Defined Functions
-- Purpose: Calculate average by city, customer total, and top customer.
-- Connection: BANKING_SYSTEM (USER1)

-- 1. Verify connection | SAFE TO RUN
SHOW USER;

-- 2. Create GET_AVG_TRANSACTION_BY_CITY | DO NOT RUN AGAIN

CREATE OR REPLACE FUNCTION GET_AVG_TRANSACTION_BY_CITY(p_city VARCHAR2)
RETURN NUMBER
IS
    v_avg NUMBER;
BEGIN
    SELECT NVL(AVG(t.Amount), 0)
    INTO v_avg
    FROM Transactions t
    JOIN Branches b ON t.BranchID = b.BranchID
    WHERE b.City = p_city;

    RETURN v_avg;
END;
/


-- 3. Test GET_AVG_TRANSACTION_BY_CITY | SAFE TO RUN
SELECT GET_AVG_TRANSACTION_BY_CITY('Cairo') AS AVG_CAIRO
FROM DUAL;

-- 4. Create GET_CUSTOMER_TOTAL_AMOUNT | DO NOT RUN AGAIN

CREATE OR REPLACE FUNCTION GET_CUSTOMER_TOTAL_AMOUNT(p_customer_id NUMBER)
RETURN NUMBER
IS
    v_total NUMBER;
BEGIN
    SELECT NVL(SUM(Amount), 0)
    INTO v_total
    FROM Transactions
    WHERE CustomerID = p_customer_id;

    RETURN v_total;
END;
/


-- 5. Test GET_CUSTOMER_TOTAL_AMOUNT | SAFE TO RUN
SELECT GET_CUSTOMER_TOTAL_AMOUNT(1) AS CUSTOMER_TOTAL
FROM DUAL;

-- 6. Create GET_TOP_CUSTOMER | DO NOT RUN AGAIN

CREATE OR REPLACE FUNCTION GET_TOP_CUSTOMER
RETURN VARCHAR2
IS
    v_name Customers.Name%TYPE;
BEGIN
    SELECT c.Name
    INTO v_name
    FROM Customers c
    JOIN (
      SELECT CustomerID, SUM(Amount) AS total_amount
        FROM Transactions
        GROUP BY CustomerID
        ORDER BY SUM(Amount) DESC, CustomerID ASC
        FETCH FIRST 1 ROW ONLY
    ) x ON x.CustomerID = c.CustomerID;

    RETURN v_name;
END;
/


-- 7. Test GET_TOP_CUSTOMER | SAFE TO RUN
SELECT GET_TOP_CUSTOMER() AS TOP_CUSTOMER
FROM DUAL;

-- 8. Verify functions | SAFE TO RUN
SELECT OBJECT_NAME, STATUS
FROM USER_OBJECTS
WHERE OBJECT_TYPE = 'FUNCTION'
  AND OBJECT_NAME IN (
      'GET_AVG_TRANSACTION_BY_CITY',
      'GET_CUSTOMER_TOTAL_AMOUNT',
      'GET_TOP_CUSTOMER'
  )
ORDER BY OBJECT_NAME;