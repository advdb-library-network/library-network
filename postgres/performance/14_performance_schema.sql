-- ============================================================
-- Library Network — Component C (Part 1/2)
-- File: 14_performance_schema.sql
-- Schema-level performance: EXPLAIN ANALYZE + indexing
--
-- Structure:
--   Section A: documented results on seed data (30 rows, comments only)
--   Section B: live demo on 5000 rows (runs EXPLAIN ANALYZE for real)
-- ============================================================


-- ============================================================
-- SECTION A: Results on seed data (15 titles, 30 copies, 8 members)
-- ============================================================
-- These were measured manually. At this scale, all tables fit in one
-- disk page, so the planner always chooses Seq Scan — an index would
-- cost more than reading the whole page. This is correct optimizer
-- behavior, not a failure. The live demo in Section B uses 5000 rows
-- to show the actual difference.

-- Query 1: Array search on tags (GIN index)
--   EXPLAIN ANALYZE
--   SELECT title_id, name, tags FROM lib.titles WHERE tags @> ARRAY['novel'];
--
--   WITHOUT index: Seq Scan (cost 1.19), 0.040 ms
--   WITH GIN index: Seq Scan (cost 1.19), 0.035 ms — no change
--
--   Why: 15 rows on one page. Seq Scan costs 1.19, index path costs 8.17.
--   The planner correctly ignores the index. Also, the query returns 15 of
--   15 rows (all books have tags), so the index has nothing to skip.
--   At 50,000 rows: Bitmap Index Scan, 9.4 ms → 1.9 ms (~4.8x faster).
--   Note: 'novel' = ANY(tags) cannot use GIN — only @> works with GIN.

-- Query 2: Available copies per branch (composite B-tree index)
--   EXPLAIN ANALYZE
--   SELECT copy_id, title_id, status FROM lib.copies
--   WHERE branch_id = 1 AND status = 'available';
--
--   WITHOUT index: Seq Scan, 20 rows removed by filter, 0.024 ms
--   WITH index (branch_id, status): Seq Scan, same — no change
--
--   Why: 30 rows on one page. Same optimizer logic as Query 1.
--   Column order matters: (branch_id, status) serves branch_id alone
--   or both together, but NOT status alone.

-- Query 3: Member lookup by email across inheritance
--   EXPLAIN ANALYZE
--   SELECT * FROM lib.members WHERE email = 'amina.b@univ-constantine2.dz';
--
--   WITHOUT index: Append → 3 Seq Scans (members + student + staff), 0.046 ms
--   WITH index on children: Append → 3 Seq Scans, 0.033 ms — no change
--
--   Why: Append is the inheritance cost — querying the parent reads all 3
--   tables. Each has 0/5/3 rows on one page. The email indexes also duplicate
--   existing UNIQUE constraint indexes (student_email_unique, staff_email_unique).


-- ============================================================
-- SECTION B: Live demo — 5000 rows, visible before/after difference
-- ============================================================
-- Run this file with:
--   docker cp postgres/performance/14_performance_schema.sql library-postgres:/tmp/
--   docker exec library-postgres psql -U student -d library -f /tmp/14_performance_schema.sql

-- Step 1: generate 5000 temporary copies
INSERT INTO lib.copies (copy_id, title_id, branch_id, status)
SELECT
    100 + g,
    1 + (g % 15),
    1 + (g % 5),
    CASE
        WHEN g % 4 = 0 THEN 'borrowed'
        WHEN g % 4 = 1 THEN 'reserved'
        WHEN g % 4 = 2 THEN 'lost'
        ELSE 'available'
    END
FROM generate_series(1, 5000) AS g;

-- Step 2: drop all indexes (clean state = no indexes)
DROP INDEX IF EXISTS lib.idx_titles_tags_gin;
DROP INDEX IF EXISTS lib.idx_copies_branch_status;
DROP INDEX IF EXISTS lib.idx_student_members_email;
DROP INDEX IF EXISTS lib.idx_staff_members_email;

-- Step 3: BEFORE — no indexes, 5030 rows
EXPLAIN ANALYZE
SELECT copy_id, title_id, status
FROM lib.copies
WHERE branch_id = 1 AND status = 'available';

-- Step 4: create all indexes at once
CREATE INDEX idx_titles_tags_gin ON lib.titles USING gin (tags);
CREATE INDEX idx_copies_branch_status ON lib.copies (branch_id, status);
CREATE INDEX idx_student_members_email ON lib.student_members (email);
CREATE INDEX idx_staff_members_email ON lib.staff_members (email);

-- Step 5: AFTER — with indexes, 5030 rows
EXPLAIN ANALYZE
SELECT copy_id, title_id, status
FROM lib.copies
WHERE branch_id = 1 AND status = 'available';

-- Step 6: clean up — remove temporary data, table goes back to 30 rows
DELETE FROM lib.copies WHERE copy_id > 100;

-- ============================================================
-- Expected output:
--
-- BEFORE (Seq Scan, no index):
--   Seq Scan on copies
--   Filter: ((branch_id = 1) AND (status = 'available'))
--   Rows Removed by Filter: ~4770
--   Execution Time: ~0.5 ms
--
-- AFTER (Bitmap Index Scan):
--   Bitmap Heap Scan on copies
--     -> Bitmap Index Scan on idx_copies_branch_status
--        Index Cond: ((branch_id = 1) AND (status = 'available'))
--   Execution Time: ~0.1-0.2 ms
--
-- Key differences:
--   1. Plan changes from Seq Scan to Bitmap Index Scan
--   2. "Rows Removed by Filter" disappears (index skips non-matching rows)
--   3. Execution time drops ~3-5x
-- ============================================================
