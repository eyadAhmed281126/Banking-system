-- Part A - USER3 Verification
-- Purpose: Verify USER3 login and received privileges
-- Connection: BANKING_USER3 (USER3)

-- Verify Current User
SHOW USER;

-- Verify Access to USER1.BRANCHES
SELECT *
FROM USER1.BRANCHES
ORDER BY BRANCHID;

-- Verify Received Object Privileges
SELECT
    GRANTOR,
    TABLE_NAME,
    PRIVILEGE,
    GRANTABLE
FROM USER_TAB_PRIVS_RECD
WHERE TABLE_NAME = 'BRANCHES';

-- Verify USER3 System Privileges
SELECT
    USERNAME,
    PRIVILEGE,
    ADMIN_OPTION
FROM USER_SYS_PRIVS
ORDER BY PRIVILEGE;

-- Verify Accessible USER1 Objects
SELECT
    OWNER,
    TABLE_NAME
FROM ALL_TABLES
WHERE OWNER = 'USER1'
  AND TABLE_NAME = 'BRANCHES';
  
  