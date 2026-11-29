-- Connection: MANAGER_USER
SHOW USER;

-- Lock and unlock USER2
ALTER USER USER2 ACCOUNT LOCK;
ALTER USER USER2 ACCOUNT UNLOCK;

-- Display current session
SELECT username, sid, serial#
FROM SYS.V_$SESSION
WHERE sid = SYS_CONTEXT('USERENV', 'SID');
