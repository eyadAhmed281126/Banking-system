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
