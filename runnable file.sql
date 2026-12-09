--//! Concurrency & Transactions Part A & C
--1 01_DBA_Setup(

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

-- )

--2 Manager Setup(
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

--)

--3 User1 Grants(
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
--)



-- 4 Alter User(
-- Connection: MANAGER_USER
SHOW USER;

-- Lock and unlock USER2
ALTER USER USER2 ACCOUNT LOCK;
ALTER USER USER2 ACCOUNT UNLOCK;

-- Display current session
SELECT username, sid, serial#
FROM SYS.V_$SESSION
WHERE sid = SYS_CONTEXT('USERENV', 'SID');

--)



-- 5 Privileges Verification(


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

--)



-- Insert Transactions and Verify(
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

-- )

--//! Design & Data part 2

-- 6 Create Tables (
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

-- )


-- 7 Create Sequences (
-- Member 2 | USER1 | FREEPDB1
CREATE SEQUENCE branches_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE customers_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE transactions_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE transactions_log_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
-- )


-- 8 Create Log Table (
-- Member 2 | USER1 | FREEPDB1
CREATE TABLE Transactions_LOG (
    LogID NUMBER PRIMARY KEY,
    TransactionID NUMBER NOT NULL,
    ActionType VARCHAR2(10) NOT NULL,
    ActionTime TIMESTAMP DEFAULT SYSTIMESTAMP,
    CONSTRAINT chk_log_action CHECK (ActionType IN ('INSERT','UPDATE'))
);
-- )


-- 9 Insert Reference Data (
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
-- )


-- 10 insert Intial Transactions (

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

-- )



--//! Functions & Views
-- 11 Create Function part d (Run as USER1) (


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


--)




-- 12 Create Views Part h (Run as USER1)(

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


--)



-- part (f): Reporting Block(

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

-- )


-- part (k): Audit Trigger(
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


--)



