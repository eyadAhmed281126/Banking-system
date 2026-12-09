-- //! Part (a) - DBA & Manager Setup (SYS then MANAGER_USER)
-- Connection: SYS AS SYSDBA, FREEPDB1
SELECT USER FROM dual;
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS container_name FROM dual;

-- Create manager and role
CREATE USER MANAGER_USER IDENTIFIED BY "&manager_password";
CREATE ROLE MANAGER_ROLE;

-- Grant role privileges
GRANT CREATE SESSION, CREATE USER, ALTER USER, GRANT ANY PRIVILEGE TO MANAGER_ROLE;
GRANT SELECT ON SYS.V_$SESSION TO MANAGER_ROLE;
GRANT MANAGER_ROLE TO MANAGER_USER;
UNDEFINE manager_password

-- Connection: MANAGER_USER
SHOW USER;

-- Create users
CREATE USER USER1 IDENTIFIED BY "&owner_password";
CREATE USER USER2 IDENTIFIED BY "&employee_password";

-- Grant system privileges
GRANT CREATE SESSION TO USER1 WITH ADMIN OPTION;
GRANT CREATE TABLE, CREATE SEQUENCE, CREATE VIEW, CREATE PROCEDURE, CREATE TRIGGER TO USER1;

-- Set storage quota
ALTER USER USER1 DEFAULT TABLESPACE USERS QUOTA UNLIMITED ON USERS;
UNDEFINE owner_password
UNDEFINE employee_password

-- //! Part (b) - Design & Data (USER1): tables, sequences, log table, reference data, initial transactions
-- Member 2 | Part B | USER1 | FREEPDB1
CREATE TABLE Branches (
    BranchID NUMBER PRIMARY KEY,
    BranchName VARCHAR2(100) NOT NULL,
    City VARCHAR2(50) NOT NULL,
    ServiceFee NUMBER(10,2) NOT NULL,
    CONSTRAINT chk_service_fee CHECK (ServiceFee >= 0)
);
CREATE TABLE Customers (
    CustomerID NUMBER PRIMARY KEY,
    Name VARCHAR2(100) NOT NULL,
    Phone VARCHAR2(20) NOT NULL UNIQUE,
    DailyLimit NUMBER(10,2) NOT NULL,
    CONSTRAINT chk_daily_limit CHECK (DailyLimit >= 0)
);
CREATE TABLE Transactions (
    TransactionID NUMBER PRIMARY KEY,
    BranchID NUMBER NOT NULL,
    CustomerID NUMBER NOT NULL,
    TransDate DATE NOT NULL,
    Amount NUMBER(10,2) NOT NULL,
    TransactionType VARCHAR2(20) NOT NULL,
    CONSTRAINT fk_trans_branch FOREIGN KEY (BranchID) REFERENCES Branches(BranchID),
    CONSTRAINT fk_trans_customer FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID),
    CONSTRAINT chk_amount CHECK (Amount > 0),
    CONSTRAINT chk_trans_type CHECK (TransactionType IN ('DEPOSIT','WITHDRAWAL','TRANSFER'))
);

-- Member 2 | USER1 | FREEPDB1
CREATE SEQUENCE branches_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE customers_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE transactions_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE transactions_log_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;

-- Member 2 | USER1 | FREEPDB1
CREATE TABLE Transactions_LOG (
    LogID NUMBER PRIMARY KEY,
    TransactionID NUMBER NOT NULL,
    ActionType VARCHAR2(10) NOT NULL,
    ActionTime TIMESTAMP DEFAULT SYSTIMESTAMP,
    CONSTRAINT chk_log_action CHECK (ActionType IN ('INSERT','UPDATE'))
);

-- Member 2 | USER1 | FREEPDB1 | Synthetic sample data
INSERT INTO Branches VALUES (branches_seq.NEXTVAL, 'Cairo Main Branch', 'Cairo', 25);
INSERT INTO Branches VALUES (branches_seq.NEXTVAL, 'Nasr City Branch', 'Cairo', 20);
INSERT INTO Branches VALUES (branches_seq.NEXTVAL, 'Giza Branch', 'Giza', 15);
INSERT INTO Branches VALUES (branches_seq.NEXTVAL, 'Alexandria Branch', 'Alexandria', 30);
INSERT INTO Branches VALUES (branches_seq.NEXTVAL, 'Mansoura Branch', 'Mansoura', 10);
INSERT INTO Customers VALUES (customers_seq.NEXTVAL, 'Ahmed Ali', '01000000001', 5000);
INSERT INTO Customers VALUES (customers_seq.NEXTVAL, 'Mona Hassan', '01000000002', 10000);
INSERT INTO Customers VALUES (customers_seq.NEXTVAL, 'Omar Mohamed', '01000000003', 3000);
INSERT INTO Customers VALUES (customers_seq.NEXTVAL, 'Sara Ibrahim', '01000000004', 8000);
INSERT INTO Customers VALUES (customers_seq.NEXTVAL, 'Youssef Adel', '01000000005', 15000);
COMMIT;
SELECT * FROM Branches ORDER BY BranchID;
SELECT * FROM Customers ORDER BY CustomerID;

-- Member 2 | USER1 | FREEPDB1
-- Run once after reference data on a fresh schema. IDs below assume fresh sequences.
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 1, 1, SYSDATE, 12000, 'DEPOSIT');
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 2, 1, SYSDATE, 1500, 'WITHDRAWAL');
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 3, 2, SYSDATE, 3000, 'TRANSFER');
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 4, 3, SYSDATE, 8000, 'DEPOSIT');
INSERT INTO Transactions VALUES (transactions_seq.NEXTVAL, 5, 4, SYSDATE, 2000, 'WITHDRAWAL');
COMMIT;
SELECT 'BRANCHES' AS Table_Name, COUNT(*) AS Total_Rows FROM Branches
UNION ALL SELECT 'CUSTOMERS', COUNT(*) FROM Customers
UNION ALL SELECT 'TRANSACTIONS', COUNT(*) FROM Transactions
UNION ALL SELECT 'TRANSACTIONS_LOG', COUNT(*) FROM Transactions_LOG;
SELECT T.TransactionID, C.Name AS CustomerName, B.BranchName, B.City, T.TransDate, T.Amount, T.TransactionType
FROM Transactions T JOIN Customers C ON T.CustomerID = C.CustomerID
JOIN Branches B ON T.BranchID = B.BranchID ORDER BY T.TransactionID;
SELECT sequence_name, increment_by FROM user_sequences ORDER BY sequence_name;
SELECT table_name, constraint_name, constraint_type, status FROM user_constraints
WHERE table_name IN ('BRANCHES','CUSTOMERS','TRANSACTIONS','TRANSACTIONS_LOG') ORDER BY table_name, constraint_type;
-- Optional negative tests: run individually with autocommit off, then ROLLBACK.
-- INSERT INTO Branches VALUES (1, 'Test Branch', 'Cairo', 20); -- ORA-00001
-- INSERT INTO Branches VALUES (999, NULL, 'Cairo', 20); -- ORA-01400
-- INSERT INTO Customers VALUES (999, 'Test Customer', '01000000001', 5000); -- ORA-00001
-- INSERT INTO Branches VALUES (999, 'Test Branch', 'Cairo', -25); -- ORA-02290
-- INSERT INTO Customers VALUES (999, 'Test Customer', '01000000999', -500); -- ORA-02290
-- INSERT INTO Transactions VALUES (999, 1, 1, SYSDATE, -500, 'DEPOSIT'); -- ORA-02290
-- INSERT INTO Transactions VALUES (999, 1, 1, SYSDATE, 500, 'PAYMENT'); -- ORA-02290
-- INSERT INTO Transactions VALUES (999, 999, 1, SYSDATE, 500, 'DEPOSIT'); -- ORA-02291
-- INSERT INTO Transactions VALUES (999, 1, 999, SYSDATE, 500, 'DEPOSIT'); -- ORA-02291
-- INSERT INTO Transactions_LOG VALUES (999, 1, 'DELETE', SYSTIMESTAMP); -- ORA-02290
-- ROLLBACK;

-- //! Part (c) - ALTER USER + current session SID / SERIAL# (MANAGER_USER)
-- Connection: MANAGER_USER
SHOW USER;

-- Lock and unlock USER2
ALTER USER USER2 ACCOUNT LOCK;
ALTER USER USER2 ACCOUNT UNLOCK;

-- Display current session
SELECT username, sid, serial#
FROM SYS.V_$SESSION
WHERE sid = SYS_CONTEXT('USERENV', 'SID');

-- //! Part (d) - Functions (USER1)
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

-- //! Part (e) - Stored Procedure REGISTER_TRANSACTION (USER1)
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

-- //! Part (f) - Reporting Block (USER1)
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



-- //! Part (h) - Views (USER1)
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

-- //! Part (k) - Audit Trigger on Transactions (USER1)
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

-- //! Part (a) - Object privileges granted by USER1 to USER2 (USER1)
-- Connection: USER1
SHOW USER;

-- Grant login privilege
GRANT CREATE SESSION TO USER2;

-- Run after Member 2 creates objects
GRANT SELECT ON Branches TO USER2 WITH GRANT OPTION;
GRANT SELECT ON Customers TO USER2;
GRANT SELECT ON Transactions TO USER2;
GRANT SELECT ON Transactions_LOG TO USER2;
GRANT INSERT, UPDATE ON Transactions TO USER2;
GRANT UPDATE ON Branches TO USER2;
GRANT SELECT ON transactions_seq TO USER2;


GRANT EXECUTE ON REGISTER_TRANSACTION TO USER2;

-- //! Part (a) - USER2 inserts 5 transactions (USER2)
-- Connection: USER2
SHOW USER;

-- View tables
SELECT * FROM USER1.Branches;
SELECT * FROM USER1.Customers;
SELECT * FROM USER1.Transactions;

-- Insert five transactions once
INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 1, 1, SYSDATE, 10000, 'DEPOSIT');

INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 2, 2, SYSDATE, 2000, 'WITHDRAWAL');

INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 3, 3, SYSDATE, 1000, 'TRANSFER');

INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 4, 4, SYSDATE, 7000, 'DEPOSIT');

INSERT INTO USER1.Transactions
    (TransactionID, BranchID, CustomerID, TransDate, Amount, TransactionType)
VALUES (USER1.transactions_seq.NEXTVAL, 5, 5, SYSDATE, 3000, 'WITHDRAWAL');

COMMIT;

-- Verify transactions
SELECT * FROM USER1.Transactions ORDER BY TransactionID;
SELECT COUNT(*) AS Total_Transactions FROM USER1.Transactions;

-- //! Part (a) - Privileges verification in the data dictionary (SYS / USER1 / USER2)
-- Section 1: SYS AS SYSDBA
SHOW USER;
SELECT grantee, granted_role, admin_option
FROM dba_role_privs
WHERE grantee = 'MANAGER_USER';

SELECT grantee, privilege, admin_option
FROM dba_sys_privs
WHERE grantee IN ('MANAGER_ROLE', 'USER1', 'USER2')
ORDER BY grantee, privilege;

SELECT grantee, owner, table_name, privilege
FROM dba_tab_privs
WHERE grantee = 'MANAGER_ROLE';

SELECT username, account_status, default_tablespace
FROM dba_users
WHERE username IN ('USER1', 'USER2');

SELECT username, tablespace_name, max_bytes
FROM dba_ts_quotas
WHERE username = 'USER1';

-- Section 2: USER1 (switch connection first)
SHOW USER;
SELECT table_name FROM user_tables ORDER BY table_name;

SELECT grantee, table_name, privilege, grantable
FROM user_tab_privs_made
WHERE grantee = 'USER2'
ORDER BY table_name, privilege;

-- Section 3: USER2 (switch connection first)
SHOW USER;
SELECT privilege, admin_option FROM user_sys_privs;

SELECT owner, table_name, privilege, grantable
FROM user_tab_privs_recd
WHERE owner = 'USER1'
ORDER BY table_name, privilege;

SELECT username, account_status FROM user_users;

-- //! Part (e) - Procedure tests: successful + failing calls (USER1)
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

-- //! Part (i) - Blocking demo (USER1 / USER2 / MANAGER_USER)
-- ============================================================
-- 19_Blocking_Demo.sql          Member 6 | Part (i) | FREEPDB1
-- Blocking between USER1 and USER2, observed from MANAGER_USER.
-- Three separate worksheets, one per user.
-- Select ONE step at a time and press F5. Do not run the whole file.
-- The audit trigger TRG_TRANSACTIONS_LOG must already exist.
-- ============================================================

-- ---------- STEP 0: clean start ----------
-- Connection: USER1, then USER2
ROLLBACK;

-- ---------- STEP 1: Session A ----------
-- Connection: USER1   (updates one row, NO COMMIT)
SHOW USER;
UPDATE Transactions
SET    Amount = Amount + 10
WHERE  TransactionID = (SELECT MIN(TransactionID) FROM Transactions);
-- Expected: 1 row updated.

-- ---------- STEP 2: Session A ----------
-- Connection: USER1   (the trigger logged the UPDATE)
SELECT * FROM Transactions_LOG;
-- Expected: one row with ActionType = UPDATE.

-- ---------- STEP 3: Session B ----------
-- Connection: USER2   (same row: the statement WAITS)
SHOW USER;
UPDATE USER1.Transactions
SET    Amount = Amount + 5
WHERE  TransactionID = (SELECT MIN(TransactionID) FROM USER1.Transactions);
-- Expected: the statement keeps running.

-- ---------- STEP 4: Session C ----------
-- Connection: MANAGER_USER
-- While Session B is waiting, run Query 2 of 21_V_SESSION_Monitoring.sql.
-- Expected: USER2 = WAITER (enq: TX - row lock contention),
--           USER1 = BLOCKER.

-- ---------- STEP 5: Session A ----------
-- Connection: USER1   (release the lock)
SELECT * FROM Transactions_LOG;
ROLLBACK;
-- Session B now completes: 1 row updated.

-- ---------- STEP 6: Session B ----------
-- Connection: USER2   (restore the data)
ROLLBACK;

-- ---------- STEP 7: verify ----------
-- Connection: USER1   (the rolled-back log rows are gone)
SELECT * FROM Transactions_LOG;
-- Expected: no rows selected.

-- ============================================================
-- 21_V_SESSION_Monitoring.sql   (Member 6 - Parts i, j)
-- Session C
-- Connection: MANAGER_USER, FREEPDB1
-- Uses MANAGER_ROLE privilege: SELECT ON SYS.V_$SESSION
-- Run each query separately (select it, press F5).
-- ============================================================
SHOW USER;

-- Query 1: every USER1 / USER2 session
SELECT username, sid, serial#, status, event, blocking_session
FROM   SYS.V_$SESSION
WHERE  username IN ('USER1', 'USER2')
ORDER BY username, sid;

-- Query 2: only the blocker and the waiter, with a clear label
-- (run this while Session B is still waiting)
SELECT s.username,
       s.sid,
       s.serial#,
       s.event,
       s.blocking_session,
       CASE
         WHEN s.blocking_session IS NOT NULL THEN 'WAITER  (blocked)'
         ELSE 'BLOCKER (holds the lock)'
       END AS role_in_lock
FROM   SYS.V_$SESSION s
WHERE  s.username IN ('USER1', 'USER2')
AND   (s.blocking_session IS NOT NULL
       OR s.sid IN (SELECT blocking_session
                    FROM   SYS.V_$SESSION
                    WHERE  blocking_session IS NOT NULL))
ORDER BY role_in_lock DESC;

-- //! Part (j) - Deadlock demo (USER1 / USER2)
-- ============================================================
-- 20_Deadlock_Demo.sql          Member 6 | Part (j) | FREEPDB1
-- Deadlock between USER1 and USER2 on Transactions and Branches.
-- Two separate worksheets (USER1 and USER2).
-- Select ONE statement at a time, in the exact order of the steps.
-- Never COMMIT in this demo.
-- Rows used: last TransactionID, and BranchID 1.
-- ============================================================

-- ---------- STEP 0: clean start ----------
-- Connection: USER1, then USER2
ROLLBACK;

-- ---------- STEP 1: Session A ----------
-- Connection: USER1   (locks the Transactions row)
SHOW USER;
UPDATE Transactions
SET    Amount = Amount + 1
WHERE  TransactionID = (SELECT MAX(TransactionID) FROM Transactions);
-- Expected: 1 row updated.

-- ---------- STEP 2: Session B ----------
-- Connection: USER2   (locks the Branches row)
SHOW USER;
UPDATE USER1.Branches
SET    ServiceFee = ServiceFee + 1
WHERE  BranchID = 1;
-- Expected: 1 row updated.

-- ---------- STEP 3: Session A ----------
-- Connection: USER1   (requests the Branches row held by USER2)
UPDATE Branches
SET    ServiceFee = ServiceFee + 1
WHERE  BranchID = 1;
-- This statement waits. Leave it running.

-- ---------- STEP 4: Session B ----------
-- Connection: USER2   (requests the Transactions row held by USER1)
UPDATE USER1.Transactions
SET    Amount = Amount + 1
WHERE  TransactionID = (SELECT MAX(TransactionID) FROM USER1.Transactions);
-- After a few seconds one session receives:
--   ORA-00060: deadlock detected while waiting for resource
-- Oracle rolls back only the failed STATEMENT, not the whole transaction.

-- ---------- STEP 5: Session A ----------
-- Connection: USER1   (the earlier UPDATE and its log row still exist)
SELECT * FROM Transactions_LOG;

-- ---------- STEP 6: Session A ----------
-- Connection: USER1
ROLLBACK;

-- ---------- STEP 7: Session B ----------
-- Connection: USER2
ROLLBACK;

-- ---------- STEP 8: verify ----------
-- Connection: USER1   (data restored, log empty)
SELECT TransactionID, Amount
FROM   Transactions
WHERE  TransactionID = (SELECT MAX(TransactionID) FROM Transactions);
SELECT BranchID, ServiceFee FROM Branches WHERE BranchID = 1;
SELECT * FROM Transactions_LOG;