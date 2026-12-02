
-- ============================================================
-- Library Network - Component A2
-- File: 12_library_logic.sql
-- Depends on: 10_library_schema.sql and 11_library_seed.sql
-- ============================================================

-- 1. Function: Calculate fine
-- Rule: 50 DA for each late day

CREATE OR REPLACE FUNCTION lib.calculate_fine(p_loan_id INT)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_due_date DATE;
    v_returned_on DATE;
    v_days_late INT;
BEGIN
    SELECT due_date, returned_on
    INTO v_due_date, v_returned_on
    FROM lib.loans
    WHERE loan_id = p_loan_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Loan % does not exist', p_loan_id;
    END IF;

    v_days_late :=
        COALESCE(v_returned_on, CURRENT_DATE) - v_due_date;

    IF v_days_late <= 0 THEN
        RETURN 0;
    END IF;

    RETURN v_days_late * 50.00;
END;
$$;


-- 2. Function: Count available copies
-- If branch_id is NULL, count copies in all branches.

CREATE OR REPLACE FUNCTION lib.available_copies(
    p_title_id INT,
    p_branch_id INT DEFAULT NULL
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_count INT;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM lib.copies
    WHERE title_id = p_title_id
      AND status = 'available'
      AND (p_branch_id IS NULL OR branch_id = p_branch_id);

    RETURN v_count;
END;
$$;


-- 3. Trigger function: Update copy status automatically

CREATE OR REPLACE FUNCTION lib.trg_loan_copy_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    -- A new loan means the copy is borrowed.
    IF TG_OP = 'INSERT' THEN
        UPDATE lib.copies
        SET status = 'borrowed'
        WHERE copy_id = NEW.copy_id;

    -- When a loan is returned, make the copy available,
    -- but only if no other active loan exists for this copy.
    ELSIF TG_OP = 'UPDATE'
       AND OLD.returned_on IS NULL
       AND NEW.returned_on IS NOT NULL THEN

        UPDATE lib.copies
        SET status = 'available'
        WHERE copy_id = NEW.copy_id
          AND NOT EXISTS (
              SELECT 1
              FROM lib.loans
              WHERE copy_id = NEW.copy_id
                AND returned_on IS NULL
                AND loan_id <> NEW.loan_id
          );
    END IF;

    RETURN NEW;
END;
$$;


CREATE TRIGGER loan_copy_status
AFTER INSERT OR UPDATE ON lib.loans
FOR EACH ROW
EXECUTE FUNCTION lib.trg_loan_copy_status();


-- 4. Procedure: Safe book checkout
-- SELECT FOR UPDATE locks the selected copy row.
-- The lock remains until the transaction ends.

CREATE OR REPLACE PROCEDURE lib.checkout_book(
    p_member_id INT,
    p_copy_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_copy RECORD;
BEGIN
    -- Check that the member exists.
    -- Parent-table queries include inherited child rows.
    IF NOT EXISTS (
        SELECT 1
        FROM lib.members
        WHERE member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Member % does not exist', p_member_id;
    END IF;

    -- Lock the copy to prevent two simultaneous checkouts.
    SELECT copy_id, branch_id, status
    INTO v_copy
    FROM lib.copies
    WHERE copy_id = p_copy_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Copy % does not exist', p_copy_id;
    END IF;

    IF v_copy.status <> 'available' THEN
        RAISE EXCEPTION
            'Copy % is not available (status: %)',
            p_copy_id, v_copy.status;
    END IF;

    -- Insert the loan. The trigger updates the copy status.
    INSERT INTO lib.loans (
        copy_id,
        member_id,
        branch_id,
        borrowed_on,
        due_date
    )
    VALUES (
        p_copy_id,
        p_member_id,
        v_copy.branch_id,
        CURRENT_DATE,
        CURRENT_DATE + 14
    );
END;
$$;


-- 5. View: Overdue loans

CREATE OR REPLACE VIEW lib.overdue_loans AS
SELECT
    l.loan_id,
    m.first_name || ' ' || m.last_name AS member_name,
    m.email,
    t.name AS book_title,
    b.name AS branch_name,
    l.borrowed_on,
    l.due_date,
    CURRENT_DATE - l.due_date AS days_overdue,
    lib.calculate_fine(l.loan_id) AS fine_amount
FROM lib.loans l
JOIN lib.copies c
    ON c.copy_id = l.copy_id
JOIN lib.titles t
    ON t.title_id = c.title_id
JOIN lib.branches b
    ON b.branch_id = l.branch_id
JOIN lib.members m
    ON m.member_id = l.member_id
WHERE l.returned_on IS NULL
  AND l.due_date < CURRENT_DATE;


-- 6. Materialized View: Statistics per branch

CREATE MATERIALIZED VIEW lib.branch_statistics AS
SELECT
    b.branch_id,
    b.name AS branch_name,

    (SELECT COUNT(*)
     FROM lib.copies c
     WHERE c.branch_id = b.branch_id) AS total_copies,

    (SELECT COUNT(*)
     FROM lib.copies c
     WHERE c.branch_id = b.branch_id
       AND c.status = 'available') AS available_copies,

    (SELECT COUNT(*)
     FROM lib.loans l
     WHERE l.branch_id = b.branch_id) AS total_loans,

    (SELECT COUNT(*)
     FROM lib.loans l
     WHERE l.branch_id = b.branch_id
       AND l.returned_on IS NULL) AS active_loans

FROM lib.branches b;

-- Refresh statistics after data changes:
-- REFRESH MATERIALIZED VIEW lib.branch_statistics;
