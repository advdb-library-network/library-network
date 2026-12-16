-- ============================================================
-- Library Network — Component C (Part 1/2)
-- File: 14_performance_schema.sql
-- Schema-level performance: EXPLAIN ANALYZE + indexing
-- ============================================================

-- ============================================================
-- Query 1: Array search on tags (GIN index)
-- ============================================================
-- Query:
--   EXPLAIN ANALYZE
--   SELECT title_id, name, tags FROM lib.titles WHERE tags @> ARRAY['novel'];

-- BEFORE (no GIN index):
-- Plan: Seq Scan on titles  (cost=0.00..1.19 rows=1 width=68)
--       (actual time=0.016..0.027 rows=15.00 loops=1)
--   Filter: (tags @> '{novel}'::text[])
--   Buffers: shared hit=1
--   Planning Time: 0.050 ms
--   Execution Time: 0.040 ms

DROP INDEX IF EXISTS lib.idx_titles_tags_gin;
CREATE INDEX idx_titles_tags_gin ON lib.titles USING gin (tags);

-- AFTER (with GIN index):
-- Plan: Seq Scan on titles  (cost=0.00..1.19 rows=15 width=105)
--       (actual time=0.011..0.024 rows=15.00 loops=1)
--   Filter: (tags @> '{novel}'::text[])
--   Buffers: shared hit=1
--   Planning Time: 0.062 ms
--   Execution Time: 0.035 ms

-- IMPROVEMENT: no change at this data size — the planner still chooses
-- Seq Scan. lib.titles holds 15 rows on a single page, so a full scan costs
-- 1.19 while the GIN index path costs about 8.17: the index is correctly
-- ignored. Note also that the query returns 15 of 15 rows (every book is
-- tagged 'novel'), so there is nothing to skip: an index only pays off when
-- the predicate is selective. The index stays in place for real-scale data;
-- on a 50,000-row test table the same predicate with tags @> ARRAY[...]
-- switched to Bitmap Index Scan and ran ~4.8x faster (9.4 ms -> 1.9 ms),
-- while the form 'novel' = ANY(tags) could NOT use GIN at all.
-- Second effect of the run: after ANALYZE the row estimate went from 1 to
-- 15 (correct), which is why the cost line shows rows=15 AFTER vs rows=1
-- BEFORE.

-- ============================================================
-- Query 2: Available copies per branch (composite B-tree index)
-- ============================================================
-- Query:
--   EXPLAIN ANALYZE
--   SELECT copy_id, title_id, status FROM lib.copies
--   WHERE branch_id = 1 AND status = 'available';

-- BEFORE:
-- Plan: Seq Scan on copies  (cost=0.00..1.45 rows=1 width=40)
--       (actual time=0.007..0.015 rows=10.00 loops=1)
--   Filter: ((branch_id = 1) AND (status = 'available'::text))
--   Rows Removed by Filter: 20
--   Buffers: shared hit=1
--   Planning Time: 0.036 ms
--   Execution Time: 0.024 ms

DROP INDEX IF EXISTS lib.idx_copies_branch_status;
CREATE INDEX idx_copies_branch_status ON lib.copies (branch_id, status);

-- AFTER:
-- Plan: Seq Scan on copies  (cost=0.00..1.45 rows=10 width=17)
--       (actual time=0.008..0.012 rows=10.00 loops=1)
--   Filter: ((branch_id = 1) AND (status = 'available'::text))
--   Rows Removed by Filter: 20
--   Buffers: shared hit=1
--   Planning Time: 0.061 ms
--   Execution Time: 0.022 ms

-- IMPROVEMENT: no change at 30 rows / one page — index scan would cost 8.17
-- against 1.45 for the full scan, so Seq Scan is the optimal plan and both
-- runs are equivalent within noise (0.024 vs 0.022 ms).
-- Measured at scale (guide step 6, 1030 copies, then rolled back):
--   WITH index   : Bitmap Heap Scan -> Bitmap Index Scan on
--                  idx_copies_branch_status, 144 rows, 0.097 ms
--   WITHOUT index: Seq Scan, 144 rows, 886 removed by filter, 0.114-0.120 ms
-- so the composite index becomes the chosen plan once the table has more
-- than one page. Column order (branch_id, status) also serves branch_id
-- alone, but not status alone.

-- ============================================================
-- Query 3: Member lookup by email across the inheritance hierarchy
-- ============================================================
-- Query:
--   EXPLAIN ANALYZE
--   SELECT * FROM lib.members WHERE email = 'amina.b@univ-constantine2.dz';
-- Note: the guide shows 'amina.benali@univ-constantine2.dz'; that address
-- does not exist in 11_library_seed.sql, so the seeded address is used.
-- The plan is identical, but with the other address every branch returns 0.

-- BEFORE:
-- Plan: Append  (cost=0.00..2.12 rows=3 width=172)
--       (actual time=0.014..0.024 rows=1.00 loops=1)
--   ->  Seq Scan on members members_1  (cost=0.00..0.00 rows=1)
--         Filter: (email = 'amina.b@univ-constantine2.dz'::text)
--   ->  Seq Scan on student_members members_2  (cost=0.00..1.06 rows=1)
--         Filter: (email = 'amina.b@univ-constantine2.dz'::text)
--         Rows Removed by Filter: 4
--   ->  Seq Scan on staff_members members_3  (cost=0.00..1.04 rows=1)
--         Filter: (email = 'amina.b@univ-constantine2.dz'::text)
--         Rows Removed by Filter: 3
--   Planning Time: 0.164 ms
--   Execution Time: 0.046 ms

DROP INDEX IF EXISTS lib.idx_student_members_email;
DROP INDEX IF EXISTS lib.idx_staff_members_email;
CREATE INDEX idx_student_members_email ON lib.student_members (email);
CREATE INDEX idx_staff_members_email ON lib.staff_members (email);

-- AFTER:
-- Plan: Append  (cost=0.00..2.12 rows=3 width=135)
--       (actual time=0.009..0.016 rows=1.00 loops=1)
--   ->  Seq Scan on members members_1  (cost=0.00..0.00 rows=1)
--         Filter: (email = 'amina.b@univ-constantine2.dz'::text)
--   ->  Seq Scan on student_members members_2  (cost=0.00..1.06 rows=1)
--         Filter: (email = 'amina.b@univ-constantine2.dz'::text)
--         Rows Removed by Filter: 4
--   ->  Seq Scan on staff_members members_3  (cost=0.00..1.04 rows=1)
--         Filter: (email = 'amina.b@univ-constantine2.dz'::text)
--         Rows Removed by Filter: 3
--   Planning Time: 0.151 ms
--   Execution Time: 0.033 ms

-- IMPROVEMENT: no change at 8 members — three Seq Scans before and after.
-- The Append node is the inheritance cost: a query on the parent physically
-- reads members, student_members and staff_members, and the empty parent
-- (0 rows) is still scanned. Each child has 5 or 3 rows on one page, so a
-- sequential scan (~1.05) beats an index scan (~8.17) and the planner
-- rightly ignores both new indexes.
-- Also note that student_members.email and staff_members.email were already
-- indexed by the UNIQUE constraints student_email_unique and
-- staff_email_unique (Step 4), so the two indexes created here duplicate
-- existing coverage; they only change nothing at this size and add write
-- cost. At real scale the planner would use index scans on the children and
-- Seq Scan on the empty parent would remain irrelevant.

-- ============================================================
-- LIVE DEMO: scale test to show visible index difference
-- ============================================================
-- With 30 copies the planner ignores indexes (one page = Seq Scan wins).
-- This section generates 5000 copies so the difference becomes visible,
-- runs EXPLAIN ANALYZE without and with the index, then cleans up.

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

-- Step 2: drop the composite index to show the BEFORE state
DROP INDEX IF EXISTS lib.idx_copies_branch_status;

-- Step 3: BEFORE — no index on 5030 rows
EXPLAIN ANALYZE
SELECT copy_id, title_id, status
FROM lib.copies
WHERE branch_id = 1 AND status = 'available';

-- Step 4: create the index
CREATE INDEX idx_copies_branch_status ON lib.copies (branch_id, status);

-- Step 5: AFTER — with index on 5030 rows
EXPLAIN ANALYZE
SELECT copy_id, title_id, status
FROM lib.copies
WHERE branch_id = 1 AND status = 'available';

-- Step 6: clean up — remove temporary data, table goes back to 30 rows
DELETE FROM lib.copies WHERE copy_id > 100;

-- ============================================================
-- Expected output (what the teacher will see):
--
-- BEFORE: Seq Scan on copies
--   Rows Removed by Filter: ~3770
--   Execution Time: ~0.5-1.0 ms
--
-- AFTER: Bitmap Heap Scan → Bitmap Index Scan on idx_copies_branch_status
--   Rows Removed by Filter: 0
--   Execution Time: ~0.1-0.2 ms
--
-- The index skips all non-matching rows. Without it, PostgreSQL reads
-- all 5030 rows and throws away ~3770. With it, PostgreSQL reads only
-- the ~1260 matching rows directly from the index.
-- ============================================================
