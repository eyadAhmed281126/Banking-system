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
