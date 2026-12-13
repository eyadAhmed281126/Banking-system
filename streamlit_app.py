import re
from decimal import Decimal

import pandas as pd
import streamlit as st

try:
    import oracledb
except ModuleNotFoundError:
    oracledb = None


PAGE_CONFIG = {
    "Dashboard": (":material/dashboard:", "Banking overview"),
    "Data explorer": (":material/table_chart:", "Browse banking records"),
    "Register transaction": (":material/add_card:", "Record a transaction"),
    "SQL workspace": (":material/code:", "Run read-only SQL"),
}
ADMIN_PAGE_CONFIG = {
    "Dashboard": (":material/admin_panel_settings:", "Database administration overview"),
    "SQL workspace": (":material/code:", "Run read-only SQL"),
    "Access management": (":material/key:", "Manage project access"),
}
SYSTEM_PRIVILEGES = (
    "CREATE SESSION",
    "CREATE TABLE",
    "CREATE SEQUENCE",
    "CREATE VIEW",
    "CREATE PROCEDURE",
    "CREATE TRIGGER",
)
OBJECT_PRIVILEGES = {
    "Branches": ("BRANCHES", ("SELECT", "INSERT", "UPDATE", "DELETE")),
    "Customers": ("CUSTOMERS", ("SELECT", "INSERT", "UPDATE", "DELETE")),
    "Transactions": ("TRANSACTIONS", ("SELECT", "INSERT", "UPDATE", "DELETE")),
    "Transaction audit log": ("TRANSACTIONS_LOG", ("SELECT", "INSERT", "UPDATE", "DELETE")),
    "Register transaction procedure": (
        "REGISTER_TRANSACTION",
        ("EXECUTE",),
    ),
}
PROJECT_USER_FILTER = "'MANAGER_USER', 'USER1', 'USER2', 'USER3'"
MAX_ROWS = 500


class OracleDriverUnavailable(Exception):
    pass


DATABASE_ERRORS = (OracleDriverUnavailable,)
if oracledb is not None:
    DATABASE_ERRORS += (oracledb.Error,)


def connect_to_oracle(config):
    if oracledb is None:
        raise OracleDriverUnavailable(
            "The Oracle driver is not installed. Install it with "
            "`python -m pip install oracledb` and restart the app."
        )

    dsn = oracledb.makedsn(
        config["host"],
        config["port"],
        service_name=config["service_name"],
    )
    connection_options = {
        "user": config["username"],
        "password": config["password"],
        "dsn": dsn,
    }
    if config.get("connection_mode") == "SYSDBA":
        connection_options["mode"] = oracledb.AUTH_MODE_SYSDBA
    return oracledb.connect(**connection_options)


def verify_connection(config):
    with connect_to_oracle(config) as connection:
        with connection.cursor() as cursor:
            cursor.execute(
                """
                SELECT USER, SYS_CONTEXT('USERENV', 'SERVICE_NAME'),
                       SYS_CONTEXT('USERENV', 'ISDBA')
                FROM DUAL
                """
            )
            return cursor.fetchone()


def is_admin_connection(config):
    return (
        config.get("connection_mode") == "SYSDBA"
        or config["username"].upper() == "MANAGER_USER"
    )


def can_manage_access(config):
    return (
        is_admin_connection(config)
        or config["username"].upper() == "USER1"
    )


def render_access_management(config):
    username = config["username"].upper()
    is_sysdba = config.get("connection_mode") == "SYSDBA"
    is_manager = username == "MANAGER_USER"
    is_owner = username == "USER1"

    if not can_manage_access(config):
        st.error("This database account is not permitted to manage project access.")
        return

    try:
        user_view = "DBA_USERS" if is_sysdba else "ALL_USERS"
        project_users, _ = fetch_frame(
            config,
            f"""
            SELECT USERNAME
            FROM {user_view}
            WHERE USERNAME IN ({PROJECT_USER_FILTER})
            ORDER BY USERNAME
            """,
        )
    except DATABASE_ERRORS as error:
        show_database_error(error)
        return

    available_grantees = [
        user
        for user in project_users["USERNAME"].tolist()
        if user.upper() != username and user.upper() != "SYS"
    ]
    if not available_grantees:
        st.warning("No other project accounts are available to receive grants.")
        return

    if is_manager:
        privilege_type = "System privileges"
        st.caption(
            "Manager access is limited to this app's approved system privileges. "
            "Object grants require USER1 or SYSDBA."
        )
    elif is_owner:
        privilege_type = "Object privileges"
        st.caption(
            "As USER1, you can grant or revoke privileges on objects in your schema."
        )
    else:
        privilege_type = st.selectbox(
            "Privilege category",
            ["System privileges", "Object privileges"],
            key="access_privilege_category",
        )

    with st.form("manage_project_access", border=True):
        grantee = st.selectbox("Project account", available_grantees)
        action = st.selectbox("Action", ["Grant", "Revoke"])

        if privilege_type == "System privileges":
            privilege = st.selectbox("System privilege", SYSTEM_PRIVILEGES)
            object_name = None
        else:
            object_label = st.selectbox("Database object", list(OBJECT_PRIVILEGES))
            object_name, privileges = OBJECT_PRIVILEGES[object_label]
            privilege = st.selectbox("Object privilege", privileges)

        confirmed = st.checkbox("Confirm this database access change")
        submitted = st.form_submit_button(
            "Apply access change",
            type="primary",
            icon=":material/check:",
        )

    if submitted:
        if not confirmed:
            st.warning("Confirm the access change before applying it.")
        else:
            if privilege_type == "System privileges":
                target_clause = "TO" if action == "Grant" else "FROM"
                statement = (
                    f"{action.upper()} {privilege} {target_clause} {grantee}"
                )
            else:
                qualified_object = (
                    f"USER1.{object_name}" if is_sysdba else object_name
                )
                target_clause = "TO" if action == "Grant" else "FROM"
                statement = (
                    f"{action.upper()} {privilege} ON {qualified_object} "
                    f"{target_clause} {grantee}"
                )

            try:
                with connect_to_oracle(config) as connection:
                    with connection.cursor() as cursor:
                        cursor.execute(statement)
                    connection.commit()
            except DATABASE_ERRORS as error:
                show_database_error(error)
            else:
                st.success(f"{action} completed: {privilege} for {grantee}.")

    if is_sysdba:
        try:
            system_grants, _ = fetch_frame(
                config,
                f"""
                SELECT GRANTEE, PRIVILEGE, ADMIN_OPTION
                FROM DBA_SYS_PRIVS
                WHERE GRANTEE IN ({PROJECT_USER_FILTER})
                ORDER BY GRANTEE, PRIVILEGE
                """,
            )
            object_grants, _ = fetch_frame(
                config,
                f"""
                SELECT GRANTEE, TABLE_NAME, PRIVILEGE, GRANTABLE
                FROM DBA_TAB_PRIVS
                WHERE OWNER = 'USER1'
                  AND GRANTEE IN ({PROJECT_USER_FILTER})
                ORDER BY GRANTEE, TABLE_NAME, PRIVILEGE
                """,
            )
        except DATABASE_ERRORS as error:
            show_database_error(error)
        else:
            st.subheader("Current system privileges")
            st.dataframe(system_grants, hide_index=True)
            st.subheader("Current object privileges")
            st.dataframe(object_grants, hide_index=True)
    elif is_owner:
        try:
            object_grants, _ = fetch_frame(
                config,
                """
                SELECT GRANTEE, TABLE_NAME, PRIVILEGE, GRANTABLE
                FROM USER_TAB_PRIVS_MADE
                WHERE TABLE_NAME IN (
                    'BRANCHES', 'CUSTOMERS', 'TRANSACTIONS',
                    'TRANSACTIONS_LOG', 'REGISTER_TRANSACTION'
                )
                ORDER BY GRANTEE, TABLE_NAME, PRIVILEGE
                """,
            )
        except DATABASE_ERRORS as error:
            show_database_error(error)
        else:
            st.subheader("Current grants made by USER1")
            st.dataframe(object_grants, hide_index=True)


def render_manager_dashboard(config):
    users, _ = fetch_frame(
        config,
        """
        SELECT USERNAME, USER_ID, CREATED
        FROM ALL_USERS
        WHERE USERNAME IN ('MANAGER_USER', 'USER1', 'USER2', 'USER3')
        ORDER BY USERNAME
        """,
    )
    sessions, _ = fetch_frame(
        config,
        """
        SELECT SID, SERIAL#, USERNAME, STATUS, BLOCKING_SESSION,
               EVENT, SECONDS_IN_WAIT
        FROM SYS.V_$SESSION
        WHERE USERNAME IN ('MANAGER_USER', 'USER1', 'USER2', 'USER3')
        ORDER BY USERNAME, SID
        """,
    )
    active_sessions = sessions["STATUS"].eq("ACTIVE").sum()
    blocked_sessions = sessions["BLOCKING_SESSION"].notna().sum()

    metrics = st.columns(4)
    metrics[0].metric("Project accounts", f"{len(users):,}")
    metrics[1].metric("Project sessions", f"{len(sessions):,}")
    metrics[2].metric("Active sessions", f"{active_sessions:,}")
    metrics[3].metric("Blocked sessions", f"{blocked_sessions:,}")

    st.subheader("Project accounts")
    st.dataframe(users, hide_index=True)
    st.subheader("Project sessions")
    if sessions.empty:
        st.caption("No active sessions found for project accounts.")
    else:
        st.dataframe(sessions, hide_index=True)


def render_sysdba_dashboard(config):
    overview, _ = fetch_frame(
        config,
        """
        SELECT COUNT(*) AS TOTAL_USERS,
               SUM(CASE WHEN ACCOUNT_STATUS = 'OPEN' THEN 1 ELSE 0 END) AS OPEN_USERS
        FROM DBA_USERS
        """,
    )
    sessions, _ = fetch_frame(
        config,
        """
        SELECT SID, SERIAL#, USERNAME, STATUS, BLOCKING_SESSION,
               EVENT, SECONDS_IN_WAIT
        FROM V$SESSION
        WHERE TYPE = 'USER'
        ORDER BY STATUS, USERNAME, SID
        """,
    )
    project_users, _ = fetch_frame(
        config,
        """
        SELECT USERNAME, ACCOUNT_STATUS, CREATED, DEFAULT_TABLESPACE
        FROM DBA_USERS
        WHERE USERNAME IN ('MANAGER_USER', 'USER1', 'USER2', 'USER3')
        ORDER BY USERNAME
        """,
    )
    active_sessions = sessions["STATUS"].eq("ACTIVE").sum()
    blocked_sessions = sessions["BLOCKING_SESSION"].notna().sum()
    summary = overview.iloc[0]

    metrics = st.columns(4)
    metrics[0].metric("Database accounts", f"{int(summary['TOTAL_USERS']):,}")
    metrics[1].metric("Open accounts", f"{int(summary['OPEN_USERS']):,}")
    metrics[2].metric("User sessions", f"{len(sessions):,}")
    metrics[3].metric("Active sessions", f"{active_sessions:,}")

    st.subheader("Banking project accounts")
    st.dataframe(project_users, hide_index=True)
    st.subheader("Database user sessions")
    if sessions.empty:
        st.caption("No user sessions are currently connected.")
    else:
        st.dataframe(sessions, hide_index=True)
    st.caption(f"Sessions currently blocked: {blocked_sessions:,}")


def fetch_frame(config, sql, params=None, read_only=False):
    with connect_to_oracle(config) as connection:
        with connection.cursor() as cursor:
            if read_only:
                cursor.execute("SET TRANSACTION READ ONLY")
            cursor.execute(sql, params or {})
            columns = [column[0] for column in cursor.description]
            rows = cursor.fetchmany(MAX_ROWS + 1)

    truncated = len(rows) > MAX_ROWS
    frame = pd.DataFrame(rows[:MAX_ROWS], columns=columns)
    return frame, truncated


def disconnect():
    st.session_state["oracle_connected"] = False
    st.session_state["oracle_config"] = None
    st.session_state["oracle_password"] = ""
    st.session_state["query_result"] = None
    st.session_state["query_truncated"] = False


def show_database_error(error):
    st.error(f"Database operation failed: {error}")


def show_connection_error(config, error):
    if config.get("connection_mode") == "SYSDBA" and "ORA-01031" in str(error):
        st.error(
            "Oracle rejected the SYSDBA connection. Confirm the SYS password "
            "and that this account is authorized for SYSDBA access."
        )
    else:
        show_database_error(error)


st.set_page_config(
    page_title="Banking system",
    page_icon=":material/account_balance:",
    layout="wide",
)

st.session_state.setdefault("oracle_connected", False)
st.session_state.setdefault("oracle_config", None)
st.session_state.setdefault("query_result", None)

with st.sidebar:
    st.title("Banking system")
    st.caption("Oracle database workspace")

    if st.session_state["oracle_connected"]:
        config = st.session_state["oracle_config"]
        st.badge(
            (
                f"Connected · {config['username']}@{config['service_name']}"
                + (" · SYSDBA" if config.get("connection_mode") == "SYSDBA" else "")
            ),
            icon=":material/check_circle:",
            color="green",
        )
        st.button(
            "Disconnect",
            icon=":material/link_off:",
            on_click=disconnect,
            width="stretch",
        )
    else:
        st.subheader("Database connection")
        st.caption("Connect as USER1, USER2, MANAGER_USER, or SYS with SYSDBA.")
        with st.form("oracle_connection"):
            host = st.text_input("Host", placeholder="localhost")
            port = st.number_input("Port", min_value=1, max_value=65535, value=1521)
            service_name = st.text_input("Service name", placeholder="e.g. FREEPDB1")
            username = st.text_input("Username")
            connection_mode = st.selectbox(
                "Connection mode", ["Standard user", "SYSDBA"]
            )
            password = st.text_input("Password", type="password", key="oracle_password")
            if connection_mode == "SYSDBA":
                st.warning(
                    "SYSDBA grants full database administration privileges. "
                    "Use only with the SYS account when required."
                )
            connect_clicked = st.form_submit_button(
                "Connect",
                type="primary",
                icon=":material/link:",
                width="stretch",
            )

        if connect_clicked:
            if not all((host.strip(), service_name.strip(), username.strip(), password)):
                st.error("Enter the host, service name, username, and password.")
            elif connection_mode == "SYSDBA" and username.strip().upper() != "SYS":
                st.error("For this app, SYSDBA mode requires the SYS username.")
            else:
                config = {
                    "host": host.strip(),
                    "port": int(port),
                    "service_name": service_name.strip(),
                    "username": username.strip(),
                    "password": password,
                    "connection_mode": connection_mode,
                }
                try:
                    database_user, connected_service, is_dba = verify_connection(config)
                except DATABASE_ERRORS as error:
                    st.session_state["oracle_connected"] = False
                    st.session_state["oracle_config"] = None
                    show_connection_error(config, error)
                else:
                    st.session_state["oracle_connected"] = True
                    st.session_state["oracle_config"] = config
                    st.success(
                        f"Connected as {database_user} to {connected_service}"
                        + (" with SYSDBA privileges." if is_dba == "TRUE" else ".")
                    )

    current_config = st.session_state.get("oracle_config")
    if current_config and is_admin_connection(current_config):
        available_pages = ADMIN_PAGE_CONFIG
    elif current_config and current_config["username"].upper() == "USER1":
        available_pages = {
            **PAGE_CONFIG,
            "Access management": ADMIN_PAGE_CONFIG["Access management"],
        }
    else:
        available_pages = PAGE_CONFIG
    if st.session_state.get("active_page") not in available_pages:
        st.session_state["active_page"] = "Dashboard"
    page = st.selectbox("Workspace", list(available_pages), key="active_page")
    st.caption("Credentials are kept in this browser session only.")

page_config = available_pages
page_icon, page_description = page_config[page]
st.title(page, icon=page_icon)
st.caption(page_description)

if not st.session_state["oracle_connected"]:
    st.info(
        "Connect from the sidebar. Use USER1 or USER2 for banking records, "
        "MANAGER_USER for project administration, or SYS with SYSDBA mode "
        "for the database administration dashboard."
    )
    st.stop()

config = st.session_state["oracle_config"]

if page == "Dashboard":
    if config.get("connection_mode") == "SYSDBA":
        try:
            render_sysdba_dashboard(config)
        except DATABASE_ERRORS as error:
            show_database_error(error)
        st.warning(
            "You are connected with SYSDBA privileges. Keep this session "
            "administrative and disconnect when finished."
        )
    elif config["username"].upper() == "MANAGER_USER":
        try:
            render_manager_dashboard(config)
        except DATABASE_ERRORS as error:
            show_database_error(error)
    else:
        try:
            overview, _ = fetch_frame(
                config,
                """
                SELECT
                    (SELECT COUNT(*) FROM USER1.Branches) AS BRANCHES,
                    (SELECT COUNT(*) FROM USER1.Customers) AS CUSTOMERS,
                    (SELECT COUNT(*) FROM USER1.Transactions) AS TRANSACTIONS,
                    (SELECT NVL(SUM(Amount), 0) FROM USER1.Transactions) AS TOTAL_AMOUNT
                FROM DUAL
                """,
            )
            transaction_summary, _ = fetch_frame(
                config,
                """
                SELECT TransactionType, COUNT(*) AS TotalTransactions,
                       SUM(Amount) AS TotalAmount
                FROM USER1.Transactions
                GROUP BY TransactionType
                ORDER BY TransactionType
                """,
            )
            recent_transactions, _ = fetch_frame(
                config,
                """
                SELECT t.TransactionID, c.Name AS CustomerName,
                       b.BranchName, t.TransDate, t.TransactionType, t.Amount
                FROM USER1.Transactions t
                JOIN USER1.Customers c ON c.CustomerID = t.CustomerID
                JOIN USER1.Branches b ON b.BranchID = t.BranchID
                ORDER BY t.TransDate DESC, t.TransactionID DESC
                FETCH FIRST 10 ROWS ONLY
                """,
            )
        except DATABASE_ERRORS as error:
            show_database_error(error)
        else:
            metrics = overview.iloc[0]
            columns = st.columns(4)
            columns[0].metric("Branches", f"{int(metrics['BRANCHES']):,}")
            columns[1].metric("Customers", f"{int(metrics['CUSTOMERS']):,}")
            columns[2].metric("Transactions", f"{int(metrics['TRANSACTIONS']):,}")
            columns[3].metric(
                "Recorded transaction value", f"{metrics['TOTAL_AMOUNT']:,.2f}"
            )

            st.subheader("Transactions by type")
            if transaction_summary.empty:
                st.caption("No transactions have been recorded.")
            else:
                st.bar_chart(
                    transaction_summary,
                    x="TRANSACTIONTYPE",
                    y="TOTALTRANSACTIONS",
                    x_label="Transaction type",
                    y_label="Transactions",
                )

            st.subheader("Recent transactions")
            st.dataframe(recent_transactions, hide_index=True)

elif page == "Data explorer":
    table_options = {
        "Branches": ("USER1.Branches", "BranchID"),
        "Customers": ("USER1.Customers", "CustomerID"),
        "Transactions": ("USER1.Transactions", "TransactionID"),
        "Audit log": ("USER1.Transactions_LOG", "LogID"),
    }
    selected_table = st.selectbox("Dataset", list(table_options))
    table_name, order_column = table_options[selected_table]
    try:
        records, truncated = fetch_frame(
            config,
            (
                f"SELECT * FROM {table_name} ORDER BY {order_column} "
                f"FETCH FIRST {MAX_ROWS + 1} ROWS ONLY"
            ),
        )
    except DATABASE_ERRORS as error:
        show_database_error(error)
    else:
        if truncated:
            st.caption(f"Showing the first {MAX_ROWS} rows.")
        st.dataframe(records, hide_index=True)
        st.download_button(
            "Download CSV",
            data=records.to_csv(index=False).encode("utf-8"),
            file_name=f"{table_name.lower()}.csv",
            mime="text/csv",
            icon=":material/download:",
        )

elif page == "Register transaction":
    try:
        branches, _ = fetch_frame(
            config,
            "SELECT BranchID, BranchName FROM USER1.Branches ORDER BY BranchID",
        )
        customers, _ = fetch_frame(
            config,
            "SELECT CustomerID, Name FROM USER1.Customers ORDER BY CustomerID",
        )
    except DATABASE_ERRORS as error:
        show_database_error(error)
    else:
        if branches.empty or customers.empty:
            st.warning(
                "Add at least one branch and one customer before registering a transaction."
            )
        else:
            branch_options = list(zip(branches["BRANCHID"], branches["BRANCHNAME"]))
            customer_options = list(zip(customers["CUSTOMERID"], customers["NAME"]))
            with st.form("register_transaction", border=True):
                branch = st.selectbox(
                    "Branch",
                    branch_options,
                    format_func=lambda item: f"{item[1]} (ID {item[0]})",
                )
                customer = st.selectbox(
                    "Customer",
                    customer_options,
                    format_func=lambda item: f"{item[1]} (ID {item[0]})",
                )
                transaction_type = st.selectbox(
                    "Transaction type", ["DEPOSIT", "WITHDRAWAL", "TRANSFER"]
                )
                amount = st.number_input(
                    "Amount",
                    min_value=0.01,
                    step=10.00,
                    format="%.2f",
                )
                submit_transaction = st.form_submit_button(
                    "Register transaction",
                    type="primary",
                    icon=":material/check:",
                )

            if submit_transaction:
                try:
                    with connect_to_oracle(config) as connection:
                        with connection.cursor() as cursor:
                            cursor.callproc(
                                "USER1.REGISTER_TRANSACTION",
                                [
                                    branch[0],
                                    customer[0],
                                    transaction_type,
                                    Decimal(str(amount)),
                                ],
                            )
                        connection.commit()
                except DATABASE_ERRORS as error:
                    show_database_error(error)
                else:
                    st.success(
                        f"{transaction_type.title()} of {amount:,.2f} registered "
                        f"for {customer[1]} at {branch[1]}."
                    )

elif page == "SQL workspace":
    st.caption(
        "Queries run in a read-only Oracle transaction. Results are limited to "
        f"{MAX_ROWS} rows. Enter one SELECT statement."
    )
    if config.get("connection_mode") == "SYSDBA":
        default_query = (
            "SELECT USERNAME, ACCOUNT_STATUS, CREATED "
            "FROM DBA_USERS ORDER BY USERNAME"
        )
    elif config["username"].upper() == "MANAGER_USER":
        default_query = (
            "SELECT SID, SERIAL#, USERNAME, STATUS, BLOCKING_SESSION, "
            "EVENT, SECONDS_IN_WAIT FROM SYS.V_$SESSION "
            "WHERE USERNAME IN ('MANAGER_USER', 'USER1', 'USER2', 'USER3') "
            "ORDER BY USERNAME, SID"
        )
    else:
        default_query = (
            "SELECT t.TransactionID, c.Name AS CustomerName, "
            "b.BranchName, t.TransactionType, t.Amount, t.TransDate "
            "FROM USER1.Transactions t "
            "JOIN USER1.Customers c ON c.CustomerID = t.CustomerID "
            "JOIN USER1.Branches b ON b.BranchID = t.BranchID "
            "ORDER BY TransDate DESC"
        )
    with st.form("read_only_sql", border=True):
        sql_text = st.text_area(
            "SQL query",
            value=default_query,
            height=180,
        )
        run_query = st.form_submit_button(
            "Run query",
            type="primary",
            icon=":material/play_arrow:",
        )

    if run_query:
        st.session_state["query_result"] = None
        st.session_state["query_truncated"] = False
        statement = sql_text.strip()
        if statement.endswith(";"):
            statement = statement[:-1].rstrip()
        if not re.match(r"^(SELECT|WITH)\b", statement, flags=re.IGNORECASE):
            st.error("Only SELECT queries are allowed in this workspace.")
        elif ";" in statement:
            st.error("Enter a single SQL statement without embedded semicolons.")
        else:
            try:
                result, truncated = fetch_frame(
                    config,
                    statement,
                    read_only=True,
                )
            except DATABASE_ERRORS as error:
                show_database_error(error)
            else:
                st.session_state["query_result"] = result
                st.session_state["query_truncated"] = truncated

    result = st.session_state.get("query_result")
    if result is not None:
        if st.session_state.get("query_truncated", False):
            st.caption(f"Showing the first {MAX_ROWS} rows.")
        st.dataframe(result, hide_index=True)
        st.download_button(
            "Download results as CSV",
            data=result.to_csv(index=False).encode("utf-8"),
            file_name="query_results.csv",
            mime="text/csv",
            icon=":material/download:",
        )

elif page == "Access management":
    render_access_management(config)
