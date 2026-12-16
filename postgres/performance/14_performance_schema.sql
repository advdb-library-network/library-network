-- ============================================================
-- Library Network — Component C (PostgreSQL Performance Study)
-- File: 14_performance_schema.sql
--
-- Generates realistic volume (10,000 titles + 50,000 copies),
-- measures three queries with EXPLAIN (ANALYZE, BUFFERS) before
-- and after indexing, then cleans up.
--
-- Run with:
--   docker cp postgres/performance/14_performance_schema.sql library-postgres:/tmp/
--   docker exec library-postgres psql -U student -d library -f /tmp/14_performance_schema.sql
-- ============================================================


-- ============================================================
-- STEP 1: Generate realistic data volume
-- ============================================================

-- 10,000 titles with varied tags (IDs 16–10015, avoids conflict with seed 1–15)
INSERT INTO lib.titles (title_id, name, isbn, category_id, publication_year, tags, language)
SELECT
    15 + g,
    'Title ' || g,
    'GEN-ISBN-' || g,
    1 + (g % 8),
    2000 + (g % 25),
    CASE
        WHEN g % 6 = 0 THEN ARRAY['database', 'SQL', 'relational']
        WHEN g % 6 = 1 THEN ARRAY['algorithms', 'graphs', 'complexity']
        WHEN g % 6 = 2 THEN ARRAY['networks', 'security', 'protocols']
        WHEN g % 6 = 3 THEN ARRAY['novel', 'fiction', 'literature']
        WHEN g % 6 = 4 THEN ARRAY['history', 'culture', 'society']
        ELSE ARRAY['mathematics', 'analysis', 'algebra']
    END,
    CASE WHEN g % 3 = 0 THEN 'fr' WHEN g % 3 = 1 THEN 'en' ELSE 'ar' END
FROM generate_series(1, 10000) AS g;

-- 50,000 copies referencing all titles (IDs 1–10015), spread across 5 branches
INSERT INTO lib.copies (copy_id, title_id, branch_id, status)
SELECT
    100 + g,
    1 + (g % 10015),
    1 + (g % 5),
    CASE
        WHEN g % 4 = 0 THEN 'borrowed'
        WHEN g % 4 = 1 THEN 'reserved'
        WHEN g % 4 = 2 THEN 'lost'
        ELSE 'available'
    END
FROM generate_series(1, 50000) AS g;


-- ============================================================
-- STEP 2: Drop performance indexes (clean state)
-- ============================================================

DROP INDEX IF EXISTS lib.idx_titles_tags_gin;
DROP INDEX IF EXISTS lib.idx_copies_branch_status;
DROP INDEX IF EXISTS lib.idx_copies_title_id;


-- ============================================================
-- STEP 3: BEFORE — queries without indexes
-- ============================================================

-- Query 1: Find books tagged 'database' (array search — needs GIN)
\echo
\echo '===== QUERY 1 BEFORE (no GIN index on tags) ====='
EXPLAIN (ANALYZE, BUFFERS)
SELECT title_id, name, tags
FROM lib.titles
WHERE tags @> ARRAY['database'];

-- Query 2: Find available copies at branch 1 (two-column filter — needs composite B-tree)
\echo
\echo '===== QUERY 2 BEFORE (no composite index on copies) ====='
EXPLAIN (ANALYZE, BUFFERS)
SELECT copy_id, title_id, status
FROM lib.copies
WHERE branch_id = 1 AND status = 'available';

-- Query 3: Find all copies of a specific book (FK column — needs B-tree)
-- Note: PostgreSQL does NOT auto-create an index on FK columns (only on
-- the referenced PK). So copies.title_id has no index by default.
\echo
\echo '===== QUERY 3 BEFORE (no index on copies.title_id) ====='
EXPLAIN (ANALYZE, BUFFERS)
SELECT copy_id, branch_id, status
FROM lib.copies
WHERE title_id = 500;


-- ============================================================
-- STEP 4: Create indexes
-- ============================================================

-- GIN index: indexes each element inside the tags array separately.
-- Needed because B-tree indexes the array as a whole, not individual elements.
-- Works with the @> (contains) operator, NOT with = ANY().
CREATE INDEX idx_titles_tags_gin ON lib.titles USING gin (tags);

-- Composite B-tree: indexes (branch_id, status) as a pair.
-- Serves queries filtering by branch_id alone or branch_id + status,
-- but NOT status alone (column order matters).
CREATE INDEX idx_copies_branch_status ON lib.copies (branch_id, status);

-- B-tree on FK column: copies.title_id has a FK constraint but no index.
-- Without it, "find all copies of book X" scans the entire copies table.
CREATE INDEX idx_copies_title_id ON lib.copies (title_id);


-- ============================================================
-- STEP 5: AFTER — same queries with indexes
-- ============================================================

\echo
\echo '===== QUERY 1 AFTER (with GIN index on tags) ====='
EXPLAIN (ANALYZE, BUFFERS)
SELECT title_id, name, tags
FROM lib.titles
WHERE tags @> ARRAY['database'];

\echo
\echo '===== QUERY 2 AFTER (with composite index on copies) ====='
EXPLAIN (ANALYZE, BUFFERS)
SELECT copy_id, title_id, status
FROM lib.copies
WHERE branch_id = 1 AND status = 'available';

\echo
\echo '===== QUERY 3 AFTER (with B-tree index on copies.title_id) ====='
EXPLAIN (ANALYZE, BUFFERS)
SELECT copy_id, branch_id, status
FROM lib.copies
WHERE title_id = 500;


-- ============================================================
-- STEP 6: Clean up — remove generated data
-- ============================================================

DELETE FROM lib.copies WHERE copy_id > 100;
DELETE FROM lib.titles WHERE title_id > 15;


-- ============================================================
-- INDEX TRADE-OFF DISCUSSION
-- ============================================================
-- Indexes are not free. Each index adds two costs:
--
-- 1. STORAGE: every index is a separate data structure stored on disk
--    alongside the table. For 50,000 copies, the composite index
--    (branch_id, status) adds ~1-2 MB. The GIN index on 10,000 titles
--    adds ~0.5-1 MB. On a large production database with millions of
--    rows, indexes can double or triple the total storage.
--
-- 2. WRITE OVERHEAD: every INSERT, UPDATE, or DELETE on the table must
--    also update every index on that table. With 3 indexes on copies,
--    each new copy triggers 3 index updates in addition to the table
--    write. On a write-heavy table (like loans with thousands of
--    checkouts per day), too many indexes slow down writes noticeably.
--
-- The trade-off is: faster reads vs slower writes + more storage.
-- You add indexes only on columns that are filtered or sorted frequently
-- in queries. A column that is rarely used in WHERE or ORDER BY does
-- not need an index — it would only slow down writes for no benefit.
--
-- In our case: branch_id + status is filtered on every "available copies"
-- search (high-frequency read), so the index is worth the write cost.
-- title_id is filtered every time a librarian looks up copies of a book.
-- tags is searched when users browse the catalog by keyword.
-- ============================================================
