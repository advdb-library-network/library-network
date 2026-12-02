
-- ============================================================
-- Library Network - Component A2
-- File: 13_library_security.sql
-- Depends on: 10, 11 and 12
-- ============================================================

-- 1. Create roles if they do not already exist

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'lib_reader'
    ) THEN
        CREATE ROLE lib_reader NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'lib_staff'
    ) THEN
        CREATE ROLE lib_staff NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'lib_admin'
    ) THEN
        CREATE ROLE lib_admin NOLOGIN;
    END IF;
END
$$;


-- 2. Reader permissions: read-only access

GRANT USAGE ON SCHEMA lib TO lib_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA lib TO lib_reader;


-- 3. Staff permissions: manage loans, fines and copy status

GRANT USAGE ON SCHEMA lib TO lib_staff;
GRANT SELECT ON ALL TABLES IN SCHEMA lib TO lib_staff;

GRANT INSERT, UPDATE ON lib.loans TO lib_staff;
GRANT INSERT, UPDATE ON lib.fines TO lib_staff;
GRANT UPDATE (status) ON lib.copies TO lib_staff;


-- 4. Admin permissions: full access

GRANT USAGE ON SCHEMA lib TO lib_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA lib TO lib_admin;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA lib TO lib_admin;


-- 5. Row-Level Security on loans

ALTER TABLE lib.loans ENABLE ROW LEVEL SECURITY;
ALTER TABLE lib.loans FORCE ROW LEVEL SECURITY;

-- Staff can access only loans from their assigned branch.
CREATE POLICY staff_own_branch
ON lib.loans
FOR ALL
TO lib_staff
USING (
    branch_id =
    NULLIF(current_setting('app.current_branch_id', true), '')::INT
)
WITH CHECK (
    branch_id =
    NULLIF(current_setting('app.current_branch_id', true), '')::INT
);

-- Admin can access all loans.
CREATE POLICY admin_all
ON lib.loans
FOR ALL
TO lib_admin
USING (true)
WITH CHECK (true);


-- 6. Explicit function permissions

REVOKE ALL ON FUNCTION lib.calculate_fine(INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION lib.available_copies(INT, INT) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION lib.calculate_fine(INT)
TO lib_reader, lib_staff, lib_admin;

GRANT EXECUTE ON FUNCTION lib.available_copies(INT, INT)
TO lib_reader, lib_staff, lib_admin;

GRANT EXECUTE ON PROCEDURE lib.checkout_book(INT, INT)
TO lib_staff, lib_admin;
