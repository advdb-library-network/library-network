-- =============================================================================
-- Library Network — Schema & Tables
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS lib;

-- Composite type: a postal address stored as a single value.
CREATE TYPE lib.address_t AS (
    street TEXT,
    city   TEXT,
    zip    TEXT
);

-- -----------------------------------------------------------------------------
-- Lookup tables
-- -----------------------------------------------------------------------------

-- Physical branches. addr uses the composite type above, so an address is a
-- single column value rather than three separate columns.
CREATE TABLE lib.branches (
    branch_id INT PRIMARY KEY,
    name      TEXT NOT NULL UNIQUE,
    addr      lib.address_t,
    phone     TEXT
);

-- Subject categories used to classify books.
CREATE TABLE lib.categories (
    category_id INT PRIMARY KEY,
    name        TEXT NOT NULL UNIQUE,
    description TEXT
);

-- -----------------------------------------------------------------------------
-- Authors and titles
-- -----------------------------------------------------------------------------

CREATE TABLE lib.authors (
    author_id   INT PRIMARY KEY,
    first_name  TEXT NOT NULL,
    last_name   TEXT NOT NULL,
    birth_year  INT,
    nationality TEXT,
    CONSTRAINT authors_birth_year_chk
        CHECK (birth_year > 1800 AND birth_year <= 2010)
);

CREATE TABLE lib.titles (
    title_id         INT PRIMARY KEY,
    name             TEXT NOT NULL,
    isbn             TEXT UNIQUE,
    category_id      INT NOT NULL
                     REFERENCES lib.categories (category_id),
    publication_year INT,
    publisher        TEXT,
    tags             TEXT[],
    language         TEXT DEFAULT 'fr',
    CONSTRAINT titles_publication_year_chk
        CHECK (publication_year > 1900),
    CONSTRAINT titles_language_chk
        CHECK (language IN ('fr', 'en', 'ar'))
);

-- Junction table: a title may have several authors, an author several titles.
CREATE TABLE lib.title_authors (
    title_id  INT REFERENCES lib.titles (title_id),
    author_id INT REFERENCES lib.authors (author_id),
    PRIMARY KEY (title_id, author_id)
);

-- -----------------------------------------------------------------------------
-- Members (inheritance hierarchy)
-- -----------------------------------------------------------------------------

CREATE TABLE lib.members (
    member_id         INT NOT NULL,
    first_name        TEXT NOT NULL,
    last_name         TEXT NOT NULL,
    email             TEXT NOT NULL,
    addr              lib.address_t,
    phone             TEXT,
    registration_date DATE DEFAULT CURRENT_DATE,
    home_branch_id    INT REFERENCES lib.branches (branch_id)
);

CREATE TABLE lib.student_members (
    university      TEXT NOT NULL,
    student_id      TEXT,
    graduation_year INT CHECK (graduation_year >= 2020)
) INHERITS (lib.members);

CREATE TABLE lib.staff_members (
    position   TEXT NOT NULL,
    department TEXT
) INHERITS (lib.members);

-- PostgreSQL does not propagate primary keys or unique constraints to children.
ALTER TABLE lib.members ADD PRIMARY KEY (member_id);
ALTER TABLE lib.student_members ADD PRIMARY KEY (member_id);
ALTER TABLE lib.staff_members ADD PRIMARY KEY (member_id);

ALTER TABLE lib.members
ADD CONSTRAINT members_email_unique UNIQUE (email);

ALTER TABLE lib.student_members
ADD CONSTRAINT student_email_unique UNIQUE (email);

ALTER TABLE lib.staff_members
ADD CONSTRAINT staff_email_unique UNIQUE (email);

-- -----------------------------------------------------------------------------
-- Physical copies, loans and fines
-- -----------------------------------------------------------------------------

-- ===== Physical copies =====
CREATE TABLE lib.copies (
    copy_id          INT PRIMARY KEY,
    title_id         INT NOT NULL REFERENCES lib.titles (title_id),
    branch_id        INT NOT NULL REFERENCES lib.branches (branch_id),
    status           TEXT NOT NULL DEFAULT 'available'
                     CHECK (status IN ('available', 'borrowed', 'reserved', 'lost', 'damaged')),
    acquisition_date DATE DEFAULT CURRENT_DATE
);

-- ===== Loans (main event table) =====
CREATE TABLE lib.loans (
    loan_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    copy_id     INT NOT NULL REFERENCES lib.copies (copy_id),
    member_id   INT NOT NULL,
    branch_id   INT NOT NULL REFERENCES lib.branches (branch_id),
    borrowed_on DATE NOT NULL DEFAULT CURRENT_DATE,
    due_date    DATE NOT NULL,
    returned_on DATE,
    CONSTRAINT chk_loan_dates CHECK (due_date > borrowed_on),
    CONSTRAINT chk_return_date CHECK (returned_on IS NULL OR returned_on >= borrowed_on)
);

-- ===== Fines =====
CREATE TABLE lib.fines (
    fine_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    loan_id   INT NOT NULL REFERENCES lib.loans (loan_id),
    amount    NUMERIC(8,2) NOT NULL CHECK (amount > 0),
    reason    TEXT NOT NULL,
    paid      BOOLEAN DEFAULT FALSE,
    issued_on DATE DEFAULT CURRENT_DATE
);
