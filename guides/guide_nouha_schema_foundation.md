<div dir="rtl" lang="ar">

# دليل العمل — Nouha
## تصميم قاعدة البيانات: الجداول والأنواع والقيود

**المشروع النهائي — Polyglot Persistence Capstone**
**التاريخ:** 01/12/2026

---

## 1. ما هي مهمتك؟

مهمتك هي بناء الأساس الكامل لقاعدة البيانات PostgreSQL لنظام شبكة المكتبات. ستقومين بإنشاء جميع الجداول مع القيود (constraints)، واستخدام الميزات object-relational التي يطلبها المشروع: composite type واحد على الأقل، عمود array واحد، وتسلسل وراثي (inheritance hierarchy). ثم ستضيفين بيانات مرجعية أولية (seed data).

**المدخلات:** لا شيء — أنتِ تبدئين من الصفر
**المخرجات:**
- `postgres/initdb/10_library_schema.sql` — كل أوامر DDL (الجداول والأنواع)
- `postgres/initdb/11_library_seed.sql` — البيانات المرجعية الأولية

**التحقق:** بعد الانتهاء، شغّلي:
```bash
docker compose down -v && docker compose --profile sql up -d
docker exec advdb-postgres psql -U student -d advdb -c "\dt lib.*"
```
يجب أن تظهر 10 جداول على الأقل في schema `lib`.

---

## 2. لماذا هذا مهم؟

هذا الملف هو **الأساس الذي يبني عليه كل شيء آخر**. Malak لا تستطيع كتابة الـ functions والـ triggers بدون جداول موجودة. والبيانات المرجعية ضرورية لاختبار كل شيء.

إذا كان التصميم صحيحاً من البداية، كل شيء بعده يصبح أسهل. إذا كان فيه خطأ، كل الفريق يتأثر.

في الدفاع الشفهي (oral defense)، سيسألونك: "لماذا اخترتِ composite type هنا؟ لماذا array وليس جدول منفصل؟ لماذا inheritance؟" — يجب أن تفهمي كل قرار تصميمي.

---

## 3. المفاهيم الأساسية التي تحتاجينها

### Composite Type (النوع المركب)
بدل تكرار أعمدة العنوان (street, city, zip) في كل جدول، ننشئ نوعاً مخصصاً `address_t` ونستعمله كعمود واحد. هذا مثل `struct` في C أو `class` في Python — يجمع عدة قيم في وحدة واحدة.

### Array Column (عمود المصفوفة)
PostgreSQL يسمح بتخزين مصفوفة في عمود واحد. مثلاً `tags TEXT[]` يخزن عدة كلمات مفتاحية بدون حاجة لجدول وسيط. نستعمله عندما القيم بسيطة ولا تحتاج FK.

### Table Inheritance (وراثة الجداول)
مثل OOP: جدول أب (parent) يحتوي الأعمدة المشتركة، وجداول أبناء (children) تضيف أعمدة خاصة. في مكتبتنا: `members` هو الأب، `student_members` و `staff_members` هما الأبناء.

**⚠️ قيد مهم في PostgreSQL:** المفتاح الأساسي (PRIMARY KEY) والقيد UNIQUE على الأب **لا ينتقلان** تلقائياً إلى الأبناء. يجب إضافتهما يدوياً لكل جدول ابن. أيضاً، المفاتيح الأجنبية (FK) التي تشير إلى الأب **لا تتحقق** من صفوف الأبناء — سنشرح هذا في التقرير.

---

## 4. خطوات العمل

### الخطوة 1: إنشاء الملف `10_library_schema.sql`

أنشئي الملف في `postgres/initdb/10_library_schema.sql`. هذا الملف يُحمّل تلقائياً عند أول تشغيل للحاوية (container).

ابدئي بإنشاء الـ schema والنوع المركب:

```sql
-- ============================================================================
-- Library Network — Schema & Tables
-- Auto-loaded on first container start (after 01/02/03 chapter files)
-- Reload: docker compose down -v && docker compose --profile sql up -d
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS lib;

-- ===== النوع المركب: العنوان =====
-- بدل تكرار street/city/zip في كل جدول، نعرّف نوعاً واحداً
DROP TYPE IF EXISTS lib.address_t CASCADE;
CREATE TYPE lib.address_t AS (
    street TEXT,
    city   TEXT,
    zip    TEXT
);
```

### الخطوة 2: جداول البحث (Lookup Tables)

هذه جداول صغيرة تحتوي بيانات مرجعية ثابتة نسبياً:

```sql
-- ===== الفروع =====
CREATE TABLE lib.branches (
    branch_id INT PRIMARY KEY,
    name      TEXT NOT NULL UNIQUE,
    addr      lib.address_t,          -- استخدام النوع المركب
    phone     TEXT
);

-- ===== التصنيفات =====
CREATE TABLE lib.categories (
    category_id INT PRIMARY KEY,
    name        TEXT NOT NULL UNIQUE,
    description TEXT
);
```

**لماذا `UNIQUE` على `name`؟** لأن اسم الفرع واسم التصنيف يجب أن يكونا فريدين — لا معنى لفرعين بنفس الاسم.

### الخطوة 3: جداول الكيانات (Entity Tables)

```sql
-- ===== المؤلفون =====
CREATE TABLE lib.authors (
    author_id   INT PRIMARY KEY,
    first_name  TEXT NOT NULL,
    last_name   TEXT NOT NULL,
    birth_year  INT CHECK (birth_year > 1800 AND birth_year <= 2010),
    nationality TEXT
);

-- ===== العناوين (الكتب) =====
-- هنا نستخدم عمود array للكلمات المفتاحية
CREATE TABLE lib.titles (
    title_id         INT PRIMARY KEY,
    name             TEXT NOT NULL,
    isbn             TEXT UNIQUE,
    category_id      INT NOT NULL REFERENCES lib.categories(category_id),
    publication_year INT CHECK (publication_year > 1900),
    publisher        TEXT,
    tags             TEXT[],      -- عمود مصفوفة: ['database','SQL','programming']
    language         TEXT DEFAULT 'fr' CHECK (language IN ('fr', 'en', 'ar'))
);

-- ===== جدول وسيط: كتاب ↔ مؤلف (علاقة N:M) =====
CREATE TABLE lib.title_authors (
    title_id  INT REFERENCES lib.titles(title_id),
    author_id INT REFERENCES lib.authors(author_id),
    PRIMARY KEY (title_id, author_id)
);
```

**لماذا `tags TEXT[]` وليس جدول منفصل؟** لأن الـ tags بسيطة (مجرد نصوص)، لا تحتاج FK، ولا نبحث عنها بالـ JOIN. المصفوفة أبسط هنا. سنضيف GIN index عليها لاحقاً في Component C.

### الخطوة 4: تسلسل الوراثة (Inheritance Hierarchy)

هذا هو الجزء الأكثر تعقيداً. `members` هو الجدول الأب، و `student_members` و `staff_members` يرثان منه:

```sql
-- ===== الأعضاء: الجدول الأب =====
CREATE TABLE lib.members (
    member_id         INT NOT NULL,
    first_name        TEXT NOT NULL,
    last_name         TEXT NOT NULL,
    email             TEXT NOT NULL,
    addr              lib.address_t,    -- النوع المركب مرة ثانية
    phone             TEXT,
    registration_date DATE DEFAULT CURRENT_DATE,
    home_branch_id    INT REFERENCES lib.branches(branch_id)
);

-- ===== أعضاء طلبة =====
CREATE TABLE lib.student_members (
    university      TEXT NOT NULL,
    student_id      TEXT,
    graduation_year INT CHECK (graduation_year >= 2020)
) INHERITS (lib.members);

-- ===== أعضاء موظفون =====
CREATE TABLE lib.staff_members (
    position   TEXT NOT NULL,
    department TEXT
) INHERITS (lib.members);

-- القيود لا تنتقل بالوراثة — نضيفها يدوياً لكل جدول
ALTER TABLE lib.members ADD PRIMARY KEY (member_id);
ALTER TABLE lib.student_members ADD PRIMARY KEY (member_id);
ALTER TABLE lib.staff_members ADD PRIMARY KEY (member_id);

ALTER TABLE lib.members ADD CONSTRAINT members_email_unique UNIQUE (email);
ALTER TABLE lib.student_members ADD CONSTRAINT student_email_unique UNIQUE (email);
ALTER TABLE lib.staff_members ADD CONSTRAINT staff_email_unique UNIQUE (email);
```

**⚠️ نقطة مهمة للدفاع:** في PostgreSQL، الوراثة لا تضمن أن `member_id` فريد عبر كل الجداول (الأب والأبناء). الحل: نستعمل أرقاماً مختلفة يدوياً (الطلبة 1-999، الموظفون 1000+). في نظام إنتاجي حقيقي، نستعمل sequence مشترك.

### الخطوة 5: النسخ المادية والإعارات

```sql
-- ===== النسخ المادية =====
CREATE TABLE lib.copies (
    copy_id          INT PRIMARY KEY,
    title_id         INT NOT NULL REFERENCES lib.titles(title_id),
    branch_id        INT NOT NULL REFERENCES lib.branches(branch_id),
    status           TEXT NOT NULL DEFAULT 'available'
                     CHECK (status IN ('available','borrowed','reserved','lost','damaged')),
    acquisition_date DATE DEFAULT CURRENT_DATE
);

-- ===== الإعارات (الجدول الرئيسي للأحداث) =====
-- هذا هو الجدول الذي سيحتوي 500K+ صف في Component C
CREATE TABLE lib.loans (
    loan_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    copy_id     INT NOT NULL REFERENCES lib.copies(copy_id),
    member_id   INT NOT NULL,  -- لا FK هنا بسبب قيد الوراثة (انظري الملاحظة أدناه)
    branch_id   INT NOT NULL REFERENCES lib.branches(branch_id),
    borrowed_on DATE NOT NULL DEFAULT CURRENT_DATE,
    due_date    DATE NOT NULL,
    returned_on DATE,
    CONSTRAINT chk_loan_dates CHECK (due_date > borrowed_on),
    CONSTRAINT chk_return_date CHECK (returned_on IS NULL OR returned_on >= borrowed_on)
);

-- ===== الغرامات =====
CREATE TABLE lib.fines (
    fine_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    loan_id   INT NOT NULL REFERENCES lib.loans(loan_id),
    amount    NUMERIC(8,2) NOT NULL CHECK (amount > 0),
    reason    TEXT NOT NULL,
    paid      BOOLEAN DEFAULT FALSE,
    issued_on DATE DEFAULT CURRENT_DATE
);
```

**لماذا `loans.member_id` بدون `REFERENCES`؟**
PostgreSQL لا يدعم FK تشير إلى جدول أب في تسلسل الوراثة وتتحقق أيضاً من الأبناء. هذا قيد معروف في PostgreSQL. بدل ذلك، Malak ستكتب تحقق (validation) في الـ procedure `checkout_book`. **اذكري هذا في التقرير كقرار تصميمي واعٍ**.

### الخطوة 6: رسالة تأكيد

في نهاية الملف، أضيفي:

```sql
SELECT 'Library schema loaded: '
       || (SELECT count(*) FROM information_schema.tables
           WHERE table_schema = 'lib') || ' tables in lib schema' AS status;
```

### الخطوة 7: إنشاء ملف البيانات المرجعية `11_library_seed.sql`

أنشئي ملفاً ثانياً في `postgres/initdb/11_library_seed.sql`. هذه بيانات حقيقية صغيرة يقرأها المصحح (marker) ويستعملها الفريق للاختبار:

```sql
-- ============================================================================
-- Library Network — Reference / Seed Data
-- Hand-written rows for testing and demo. Bulk data for Component C comes later.
-- ============================================================================

-- ===== الفروع (5 فروع) =====
INSERT INTO lib.branches (branch_id, name, addr, phone) VALUES
(1, 'Bibliothèque Centrale',      ROW('Rue Didouche Mourad','Constantine','25000')::lib.address_t, '031-61-00-00'),
(2, 'Bibliothèque Universitaire',  ROW('Campus Nouvelle Ville','Constantine','25100')::lib.address_t, '031-81-11-11'),
(3, 'Médiathèque Alger',          ROW('Rue Larbi Ben Mhidi','Algiers','16000')::lib.address_t, '021-73-22-22'),
(4, 'Bibliothèque Oran',          ROW('Boulevard Emir AEK','Oran','31000')::lib.address_t, '041-33-44-55'),
(5, 'Bibliothèque Annaba',        ROW('Avenue de lALN','Annaba','23000')::lib.address_t, '038-86-77-88');

-- ===== التصنيفات (8 تصنيفات) =====
INSERT INTO lib.categories (category_id, name, description) VALUES
(1,  'Informatique',   'Programmation, bases de données, réseaux'),
(2,  'Mathématiques',  'Algèbre, analyse, probabilités'),
(3,  'Physique',       'Mécanique, électromagnétisme, optique'),
(4,  'Littérature',    'Romans, poésie, théâtre'),
(5,  'Histoire',       'Histoire ancienne et moderne'),
(6,  'Médecine',       'Sciences médicales et pharmaceutiques'),
(7,  'Droit',          'Droit civil, pénal, commercial'),
(8,  'Économie',       'Microéconomie, macroéconomie, finance');

-- ===== المؤلفون (10 مؤلفين) =====
INSERT INTO lib.authors (author_id, first_name, last_name, birth_year, nationality) VALUES
(1,  'Ramez',    'Elmasri',    1950, 'American'),
(2,  'Shamkant', 'Navathe',    1946, 'American'),
(3,  'Abraham',  'Silberschatz',1952, 'American'),
(4,  'Thomas',   'Cormen',     1956, 'American'),
(5,  'Christophe','Blaess',    1965, 'French'),
(6,  'Claude',   'Delannoy',   1945, 'French'),
(7,  'Albert',   'Camus',      1913, 'French-Algerian'),
(8,  'Kateb',    'Yacine',     1929, 'Algerian'),
(9,  'Andrew',   'Tanenbaum',  1944, 'American'),
(10, 'Mouloud',  'Feraoun',    1913, 'Algerian');

-- ===== العناوين / الكتب (15 كتاباً) =====
INSERT INTO lib.titles (title_id, name, isbn, category_id, publication_year, publisher, tags, language) VALUES
(1,  'Fundamentals of Database Systems',     '978-0-13-497067-7', 1, 2015, 'Pearson',
     ARRAY['database','SQL','relational','normalization'], 'en'),
(2,  'Database System Concepts',             '978-0-07-802215-7', 1, 2019, 'McGraw-Hill',
     ARRAY['database','SQL','transactions','concurrency'], 'en'),
(3,  'Introduction to Algorithms',           '978-0-262-03384-8', 1, 2009, 'MIT Press',
     ARRAY['algorithms','data structures','complexity'], 'en'),
(4,  'Shells Linux et Unix par la pratique', '978-2-212-11754-2', 1, 2008, 'Eyrolles',
     ARRAY['linux','shell','scripting','unix'], 'fr'),
(5,  'Programmer en Java',                  '978-2-212-11600-2', 1, 2016, 'Eyrolles',
     ARRAY['java','OOP','programming'], 'fr'),
(6,  'Computer Networks',                   '978-0-13-359414-0', 1, 2010, 'Pearson',
     ARRAY['networking','TCP/IP','protocols'], 'en'),
(7,  'Algèbre linéaire',                    '978-2-10-074235-6', 2, 2018, 'Dunod',
     ARRAY['algebra','linear','matrices'], 'fr'),
(8,  'Analyse mathématique',                '978-2-10-071234-5', 2, 2015, 'Dunod',
     ARRAY['analysis','calculus','functions'], 'fr'),
(9,  'Physique générale',                   '978-2-8041-8530-6', 3, 2014, 'De Boeck',
     ARRAY['physics','mechanics','thermodynamics'], 'fr'),
(10, 'L Étranger',                          '978-2-07-036024-8', 4, 1942, 'Gallimard',
     ARRAY['novel','existentialism','Algeria'], 'fr'),
(11, 'Nedjma',                              '978-2-02-000680-5', 4, 1956, 'Seuil',
     ARRAY['novel','Algeria','revolution'], 'fr'),
(12, 'Le Fils du pauvre',                   '978-2-02-000890-8', 4, 1950, 'Seuil',
     ARRAY['novel','Algeria','Kabylie','autobiography'], 'fr'),
(13, 'Droit constitutionnel algérien',      NULL,                7, 2020, 'OPU',
     ARRAY['law','constitution','Algeria'], 'fr'),
(14, 'Microéconomie',                       '978-2-10-078123-3', 8, 2019, 'Dunod',
     ARRAY['economics','micro','markets'], 'fr'),
(15, 'Anatomie humaine',                    '978-2-294-74529-1', 6, 2017, 'Elsevier',
     ARRAY['anatomy','medicine','body'], 'fr');

-- ===== ربط الكتب بالمؤلفين =====
INSERT INTO lib.title_authors (title_id, author_id) VALUES
(1, 1), (1, 2),   -- Elmasri & Navathe
(2, 3),            -- Silberschatz
(3, 4),            -- Cormen
(4, 5),            -- Blaess
(5, 6),            -- Delannoy
(6, 9),            -- Tanenbaum
(10, 7),           -- Camus
(11, 8),           -- Kateb Yacine
(12, 10);          -- Feraoun

-- ===== الأعضاء: طلبة (IDs 1-10) =====
INSERT INTO lib.student_members
    (member_id, first_name, last_name, email, addr, phone, home_branch_id,
     university, student_id, graduation_year)
VALUES
(1, 'Amina',   'Benaissa', 'amina.b@univ-constantine2.dz',
    ROW('Cité 500 logements','Constantine','25000')::lib.address_t, '0555-11-22-33', 1,
    'Université Constantine 2', 'L3-INF-001', 2027),
(2, 'Karim',   'Mesbah',   'karim.m@univ-constantine2.dz',
    ROW('Hai Ziadia','Constantine','25000')::lib.address_t, '0666-22-33-44', 1,
    'Université Constantine 2', 'L3-INF-002', 2027),
(3, 'Lina',    'Khelifi',  'lina.k@univ-constantine2.dz',
    ROW('Cité Boussouf','Constantine','25000')::lib.address_t, '0777-33-44-55', 2,
    'Université Constantine 2', 'M1-INF-010', 2028),
(4, 'Sofiane', 'Djelloul', 'sofiane.d@univ-annaba.dz',
    ROW('Cité Seybouse','Annaba','23000')::lib.address_t, '0555-44-55-66', 5,
    'Université Annaba', 'L2-MATH-005', 2028),
(5, 'Yasmine', 'Boudiaf',  'yasmine.b@univ-oran.dz',
    ROW('Hai Es-Salam','Oran','31000')::lib.address_t, '0666-55-66-77', 4,
    'Université Oran 1', 'M2-MED-020', 2027);

-- ===== الأعضاء: موظفون (IDs 1001-1003) =====
INSERT INTO lib.staff_members
    (member_id, first_name, last_name, email, addr, phone, home_branch_id,
     position, department)
VALUES
(1001, 'Nadia',  'Rahmouni', 'nadia.r@biblio-constantine.dz',
    ROW('Rue Ben Badis','Constantine','25000')::lib.address_t, '0555-99-88-77', 1,
    'Bibliothécaire', 'Services aux lecteurs'),
(1002, 'Farid',  'Zeroual',  'farid.z@biblio-alger.dz',
    ROW('Rue Hassiba','Algiers','16000')::lib.address_t, '0666-88-77-66', 3,
    'Responsable acquisitions', 'Acquisitions'),
(1003, 'Samira', 'Benali',   'samira.b@biblio-oran.dz',
    ROW('Boulevard Front de mer','Oran','31000')::lib.address_t, '0777-77-66-55', 4,
    'Directrice', 'Direction');

-- ===== النسخ المادية (30 نسخة) =====
INSERT INTO lib.copies (copy_id, title_id, branch_id, status, acquisition_date) VALUES
-- كتب قواعد البيانات في عدة فروع
(1,  1, 1, 'available', '2020-09-01'),
(2,  1, 1, 'available', '2020-09-01'),
(3,  1, 2, 'available', '2021-01-15'),
(4,  1, 3, 'borrowed',  '2021-01-15'),
(5,  2, 1, 'available', '2022-03-10'),
(6,  2, 2, 'available', '2022-03-10'),
(7,  2, 4, 'available', '2022-03-10'),
-- كتب خوارزميات وبرمجة
(8,  3, 1, 'available', '2019-06-01'),
(9,  3, 2, 'borrowed',  '2019-06-01'),
(10, 4, 1, 'available', '2018-02-20'),
(11, 5, 2, 'available', '2021-09-01'),
(12, 5, 3, 'available', '2021-09-01'),
(13, 6, 1, 'available', '2020-11-10'),
-- كتب رياضيات وفيزياء
(14, 7, 1, 'available', '2022-01-15'),
(15, 7, 2, 'available', '2022-01-15'),
(16, 8, 1, 'available', '2020-05-20'),
(17, 9, 3, 'available', '2019-08-01'),
-- كتب أدبية
(18, 10, 1, 'available', '2015-03-10'),
(19, 10, 3, 'available', '2015-03-10'),
(20, 10, 4, 'available', '2015-03-10'),
(21, 11, 1, 'available', '2016-05-15'),
(22, 11, 2, 'available', '2016-05-15'),
(23, 12, 1, 'available', '2017-01-20'),
-- كتب أخرى
(24, 13, 3, 'available', '2021-04-01'),
(25, 14, 4, 'available', '2020-10-10'),
(26, 14, 1, 'available', '2020-10-10'),
(27, 15, 3, 'available', '2019-07-01'),
(28, 15, 5, 'available', '2019-07-01'),
(29, 6,  5, 'available', '2023-01-01'),
(30, 3,  4, 'available', '2023-01-01');

-- ===== إعارات مرجعية (20 إعارة) =====
-- بعضها مرجع، بعضها تأخرت (overdue)، بعضها تم إرجاعها
INSERT INTO lib.loans (copy_id, member_id, branch_id, borrowed_on, due_date, returned_on) VALUES
(1,  1, 1, '2026-09-01', '2026-09-15', '2026-09-14'),
(2,  2, 1, '2026-09-05', '2026-09-19', '2026-09-18'),
(5,  3, 1, '2026-10-01', '2026-10-15', '2026-10-20'),  -- تأخرت 5 أيام
(8,  1, 1, '2026-10-10', '2026-10-24', '2026-10-23'),
(4,  4, 3, '2026-10-15', '2026-10-29', NULL),           -- لم تُرجع بعد (overdue!)
(9,  3, 2, '2026-11-01', '2026-11-15', NULL),           -- لم تُرجع (overdue!)
(11, 2, 2, '2026-11-10', '2026-11-24', '2026-11-22'),
(18, 5, 1, '2026-11-15', '2026-11-29', '2026-11-28'),
(14, 1, 1, '2026-11-20', '2026-12-04', NULL),           -- حالية
(21, 3, 1, '2026-11-25', '2026-12-09', NULL);           -- حالية

-- ===== غرامات مرجعية =====
INSERT INTO lib.fines (loan_id, amount, reason, paid) VALUES
(3, 250.00, 'Retard de 5 jours (50 DA/jour)', TRUE),
(5, 1650.00, 'Retard de 33 jours — livre non rendu', FALSE);

-- ===== تأكيد التحميل =====
SELECT 'Library seed data loaded: '
       || (SELECT count(*) FROM lib.titles) || ' titles, '
       || (SELECT count(*) FROM ONLY lib.members) || ' direct members + '
       || (SELECT count(*) FROM lib.student_members) || ' students + '
       || (SELECT count(*) FROM lib.staff_members) || ' staff, '
       || (SELECT count(*) FROM lib.copies) || ' copies, '
       || (SELECT count(*) FROM lib.loans) || ' loans'
       AS status;
```

**ملاحظة عن `ONLY`:** `SELECT * FROM lib.members` يُرجع صفوف الأب **والأبناء** معاً. `SELECT * FROM ONLY lib.members` يُرجع فقط صفوف الأب. هذا مهم جداً في الوراثة.

---

## 5. شكل الملف النهائي

بعد تنفيذ `\dt lib.*` يجب أن تظهر هذه الجداول:

```
         Schema |         Name         | Type  | Owner
        --------+----------------------+-------+---------
         lib    | authors              | table | student
         lib    | branches             | table | student
         lib    | categories           | table | student
         lib    | copies               | table | student
         lib    | fines                | table | student
         lib    | loans                | table | student
         lib    | members              | table | student
         lib    | staff_members        | table | student
         lib    | student_members      | table | student
         lib    | title_authors        | table | student
         lib    | titles               | table | student
```

وللتحقق من الوراثة:

```sql
-- يُرجع الطلبة والموظفين معاً (8 صفوف)
SELECT member_id, first_name, last_name FROM lib.members;

-- يُرجع فقط الطلبة (5 صفوف)
SELECT member_id, first_name, university FROM lib.student_members;

-- يُرجع فقط الموظفين (3 صفوف)
SELECT member_id, first_name, position FROM lib.staff_members;
```

وللتحقق من الأنواع:

```sql
-- النوع المركب
SELECT name, (addr).city, (addr).zip FROM lib.branches;

-- عمود المصفوفة
SELECT name, tags FROM lib.titles WHERE 'SQL' = ANY(tags);
```

---

## 6. الملفات المعنية

| ملف | الغرض | هل تعدّله؟ |
|-----|--------|-----------|
| `postgres/initdb/10_library_schema.sql` | كل أوامر DDL | نعم — أنشئيه |
| `postgres/initdb/11_library_seed.sql` | البيانات المرجعية | نعم — أنشئيه |
| `docker-compose.yml` | تعريف الحاوية | لا — قراءة فقط |

---

## 7. ما الذي يجب تسليمه؟

1. **`postgres/initdb/10_library_schema.sql`** — الجداول والأنواع والقيود (DDL كامل)
2. **`postgres/initdb/11_library_seed.sql`** — البيانات المرجعية (reference data)
3. **التحقق:** الأمر `docker compose down -v && docker compose --profile sql up -d` يعمل بدون أخطاء

---

## 8. أخطاء يجب تجنبها

- **لا تنسي ترتيب الجداول حسب التبعيات** — لا يمكن إنشاء `copies` قبل `titles` و `branches` لأنها تعتمد عليهما بـ FK
- **لا تضعي `PRIMARY KEY` على أعمدة الأب وتتوقعي أنها تنتقل للأبناء** — أضيفي `ALTER TABLE ... ADD PRIMARY KEY` لكل جدول ابن
- **لا تضعي `REFERENCES lib.members(member_id)` على `loans.member_id`** — FK لا تعمل مع الوراثة في PostgreSQL
- **لا تنسي `::lib.address_t` عند إدراج القيم** — PostgreSQL يحتاج cast صريح للأنواع المركبة
- **لا تستعملي نفس `member_id` لطالب وموظف** — الوراثة لا تضمن التفرد عبر الجداول

---

## 9. للمساعدة

- **ابدئي بالتحقق من كل جدول فور إنشائه** — لا تنتظري نهاية الملف. أضيفي `\d lib.branches` بعد كل CREATE TABLE أثناء التطوير
- **إذا واجهتِ خطأ عند التشغيل:** اقرئي السطر بالضبط. أغلب الأخطاء تكون ترتيب خاطئ أو فاصلة ناقصة
- **للاختبار السريع بدون `down -v`:** `docker exec -i advdb-postgres psql -U student -d advdb < postgres/initdb/10_library_schema.sql`

</div>
