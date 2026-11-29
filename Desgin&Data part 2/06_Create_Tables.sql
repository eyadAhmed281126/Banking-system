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
