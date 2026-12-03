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
