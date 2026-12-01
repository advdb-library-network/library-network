<div dir="rtl" lang="ar">

# دليل العمل — Malak
## منطق الأعمال والأمان: PL/pgSQL، المعاملات، والأدوار

**المشروع النهائي — Polyglot Persistence Capstone**
**التاريخ:** 01/12/2026

---

## 1. ما هي مهمتك؟

مهمتك هي كتابة **منطق الأعمال** (business logic) و**نموذج الأمان** (security model) لقاعدة بيانات المكتبة. ستكتبين:
- دالتين (functions) تقومان بحسابات حقيقية
- trigger واحد يحدّث حالة النسخة تلقائياً عند الإعارة والإرجاع
- procedure واحد يمثل عملية إعارة آمنة ضد التنافس (concurrency-safe)
- view واحد و materialized view واحد
- نموذج أمان بثلاثة أدوار مع row-level security

**المدخلات:** schema و seed data جاهزة من Nouha (ملفات `10_library_schema.sql` و `11_library_seed.sql`)
**المخرجات:**
- `postgres/initdb/12_library_logic.sql` — الدوال والـ trigger والـ procedure والـ views
- `postgres/initdb/13_library_security.sql` — الأدوار والصلاحيات وRLS

**التحقق:**
```bash
docker compose down -v && docker compose --profile sql up -d
docker exec -it advdb-postgres psql -U student -d advdb
```
ثم جرّبي:
```sql
SELECT lib.calculate_fine(5);         -- يجب أن يُرجع مبلغاً
SELECT lib.available_copies(1, 1);    -- يجب أن يُرجع عدد النسخ المتاحة
CALL lib.checkout_book(1, 5);         -- يجب أن ينجح
```

---

## 2. لماذا هذا مهم؟

قاعدة البيانات بدون منطق أعمال هي مجرد مخزن. الـ functions والـ triggers هي ما يجعلها **ذكية** — تحسب الغرامات تلقائياً، تمنع إعارة نسخة محجوزة، تحدّث الحالات بدون تدخل يدوي.

الجزء الأهم هو **الـ procedure الآمن ضد التنافس** (`checkout_book`). تخيّلي سيناريو: طالبان يحاولان إعارة نفس النسخة في نفس اللحظة. بدون حماية، كلاهما "يرى" النسخة متاحة ويتم إعارتها مرتين — وهذا مستحيل فيزيائياً! الحل: `SELECT ... FOR UPDATE` يقفل الصف حتى تنتهي المعاملة الأولى.

في الدفاع، سيسألونك: "أي anomaly يمنعها هذا؟ ما مستوى العزل؟ ماذا لو لم تستعملي القفل؟"

---

## 3. مفاهيم PL/pgSQL والأمان

### FUNCTION vs PROCEDURE
- **FUNCTION**: تُرجع قيمة (`RETURNS`). تُستعمل في `SELECT`. لا تستطيع عمل `COMMIT`/`ROLLBACK` بداخلها.
- **PROCEDURE**: لا تُرجع قيمة. تُستدعى بـ `CALL`. تستطيع عمل `COMMIT`/`ROLLBACK` بداخلها.

### TRIGGER
trigger هو كود يُنفَّذ تلقائياً عند حدث معين (INSERT, UPDATE, DELETE). يتكون من جزئين:
1. **Trigger function**: دالة تُرجع `TRIGGER`
2. **Trigger**: يربط الدالة بجدول وحدث

### SELECT ... FOR UPDATE
عند كتابة `SELECT ... FROM copies WHERE copy_id = 5 FOR UPDATE`، PostgreSQL **يقفل** هذا الصف. أي جلسة أخرى تحاول قراءة نفس الصف بـ `FOR UPDATE` ستنتظر حتى تنتهي الأولى. هذا يمنع **Lost Update anomaly**.

### Row-Level Security (RLS)
بدل أن يرى كل مستخدم كل البيانات، RLS يسمح لك بتقييد الصفوف حسب المستخدم. مثلاً: موظف فرع Constantine يرى فقط إعارات فرعه.

---

## 4. خطوات العمل

### الخطوة 1: الدالة الأولى — `calculate_fine`

هذه الدالة تحسب الغرامة لإعارة معينة. القاعدة: 50 DA لكل يوم تأخير بعد `due_date`.

```sql
-- ============================================================================
-- Library Network — Business Logic
-- Depends on: 10_library_schema.sql, 11_library_seed.sql
-- ============================================================================

-- ===== الدالة 1: حساب الغرامة =====
-- تأخذ رقم الإعارة وتُرجع مبلغ الغرامة (0 إذا لم يتأخر)
CREATE OR REPLACE FUNCTION lib.calculate_fine(p_loan_id INT)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_due_date    DATE;
    v_returned_on DATE;
    v_days_late   INT;
    v_rate        NUMERIC := 50.00;  -- 50 DA لكل يوم تأخير
BEGIN
    -- جلب تواريخ الإعارة
    SELECT due_date, returned_on
    INTO v_due_date, v_returned_on
    FROM lib.loans
    WHERE loan_id = p_loan_id;

    -- إذا لم توجد الإعارة
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Loan % does not exist', p_loan_id;
    END IF;

    -- حساب أيام التأخير
    -- إذا لم يُرجع بعد، نحسب من اليوم
    v_days_late := COALESCE(v_returned_on, CURRENT_DATE) - v_due_date;

    -- إذا لم يتأخر، الغرامة = 0
    IF v_days_late <= 0 THEN
        RETURN 0;
    END IF;

    RETURN v_days_late * v_rate;
END;
$$;
```

**تحقق:**
```sql
SELECT lib.calculate_fine(3);  -- الإعارة 3 تأخرت 5 أيام → 250.00
SELECT lib.calculate_fine(1);  -- الإعارة 1 أُرجعت في الوقت → 0
```

### الخطوة 2: الدالة الثانية — `available_copies`

تحسب عدد النسخ المتاحة لكتاب معين في فرع معين (أو في كل الفروع):

```sql
-- ===== الدالة 2: النسخ المتاحة =====
CREATE OR REPLACE FUNCTION lib.available_copies(
    p_title_id  INT,
    p_branch_id INT DEFAULT NULL  -- NULL = كل الفروع
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_count INT;
BEGIN
    SELECT count(*)
    INTO v_count
    FROM lib.copies
    WHERE title_id = p_title_id
      AND status = 'available'
      AND (p_branch_id IS NULL OR branch_id = p_branch_id);

    RETURN v_count;
END;
$$;
```

**تحقق:**
```sql
SELECT lib.available_copies(1, 1);    -- نسخ كتاب 1 المتاحة في فرع 1
SELECT lib.available_copies(1);       -- نسخ كتاب 1 المتاحة في كل الفروع
```

### الخطوة 3: الـ Trigger — تحديث حالة النسخة

عند إعارة كتاب (INSERT في loans)، يجب أن تتغير حالة النسخة إلى `borrowed` تلقائياً. وعند الإرجاع (UPDATE لـ returned_on)، تعود إلى `available`:

```sql
-- ===== Trigger Function =====
CREATE OR REPLACE FUNCTION lib.trg_loan_copy_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        -- إعارة جديدة: النسخة تصبح مستعارة
        UPDATE lib.copies SET status = 'borrowed'
        WHERE copy_id = NEW.copy_id;
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        -- إذا تم تحديث returned_on (الإرجاع)
        IF OLD.returned_on IS NULL AND NEW.returned_on IS NOT NULL THEN
            UPDATE lib.copies SET status = 'available'
            WHERE copy_id = NEW.copy_id;
        END IF;
        RETURN NEW;
    END IF;

    RETURN NULL;
END;
$$;

-- ===== ربط الـ Trigger بجدول الإعارات =====
CREATE TRIGGER loan_copy_status
    AFTER INSERT OR UPDATE ON lib.loans
    FOR EACH ROW
    EXECUTE FUNCTION lib.trg_loan_copy_status();
```

**تحقق:**
```sql
-- تحقق من حالة نسخة 5 (يجب أن تكون available)
SELECT copy_id, status FROM lib.copies WHERE copy_id = 5;

-- أعِر النسخة
INSERT INTO lib.loans (copy_id, member_id, branch_id, borrowed_on, due_date)
VALUES (5, 1, 1, CURRENT_DATE, CURRENT_DATE + 14);

-- الآن يجب أن تكون borrowed (بفضل الـ trigger)
SELECT copy_id, status FROM lib.copies WHERE copy_id = 5;

-- أرجع النسخة
UPDATE lib.loans SET returned_on = CURRENT_DATE
WHERE copy_id = 5 AND returned_on IS NULL;

-- يجب أن تعود available
SELECT copy_id, status FROM lib.copies WHERE copy_id = 5;
```

### الخطوة 4: الـ Procedure — `checkout_book` (عملية آمنة ضد التنافس)

هذا هو **أهم جزء في Component A**. الإعارة يجب أن تكون آمنة حتى لو حاول شخصان إعارة نفس النسخة في نفس اللحظة:

```sql
-- ===== الإعارة الآمنة =====
-- تمنع Lost Update: إذا حاولت جلستان إعارة نفس النسخة، الأولى تنجح والثانية تفشل
-- الآلية: SELECT ... FOR UPDATE يقفل صف النسخة حتى تنتهي المعاملة
CREATE OR REPLACE PROCEDURE lib.checkout_book(
    p_member_id INT,
    p_copy_id   INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_copy   RECORD;
    v_exists BOOLEAN;
BEGIN
    -- 1. التحقق من وجود العضو (عبر تسلسل الوراثة)
    SELECT EXISTS(
        SELECT 1 FROM lib.members WHERE member_id = p_member_id
    ) INTO v_exists;

    IF NOT v_exists THEN
        RAISE EXCEPTION 'Member % does not exist', p_member_id;
    END IF;

    -- 2. قفل صف النسخة — هنا يحدث السحر
    --    FOR UPDATE يمنع أي جلسة أخرى من تعديل أو قفل هذا الصف
    --    حتى تنتهي هذه المعاملة (COMMIT أو ROLLBACK)
    SELECT copy_id, title_id, branch_id, status
    INTO v_copy
    FROM lib.copies
    WHERE copy_id = p_copy_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Copy % does not exist', p_copy_id;
    END IF;

    -- 3. التحقق من أن النسخة متاحة
    IF v_copy.status != 'available' THEN
        RAISE EXCEPTION 'Copy % is not available (status: %)', p_copy_id, v_copy.status;
    END IF;

    -- 4. إنشاء الإعارة (الـ trigger سيحدّث حالة النسخة تلقائياً)
    INSERT INTO lib.loans (copy_id, member_id, branch_id, borrowed_on, due_date)
    VALUES (p_copy_id, p_member_id, v_copy.branch_id, CURRENT_DATE, CURRENT_DATE + 14);

    -- COMMIT يحدث تلقائياً عند نهاية الـ CALL (أو يمكن عمله صراحةً)
END;
$$;
```

**⚠️ هام للدفاع — الـ anomaly الممنوعة:**

هذا الـ procedure يمنع **Lost Update anomaly**. بدون `FOR UPDATE`:
1. الجلسة A تقرأ: النسخة متاحة ✓
2. الجلسة B تقرأ: النسخة متاحة ✓ (لم تتغير بعد!)
3. الجلسة A تُعير النسخة
4. الجلسة B تُعير نفس النسخة ← **خطأ! نسخة واحدة أُعيرت مرتين**

مع `FOR UPDATE`:
1. الجلسة A تقرأ **وتقفل** الصف
2. الجلسة B تحاول القراءة ← **تنتظر** (القفل)
3. الجلسة A تنتهي، الحالة تصبح `borrowed`
4. الجلسة B تقرأ ← الحالة `borrowed` ← الإعارة تُرفض ✓

**تحقق:**
```sql
-- إعارة ناجحة
CALL lib.checkout_book(2, 6);
SELECT copy_id, status FROM lib.copies WHERE copy_id = 6;  -- borrowed

-- إعارة مرفوضة (النسخة مستعارة)
CALL lib.checkout_book(3, 6);  -- ERROR: Copy 6 is not available
```

### الخطوة 5: الـ View — الإعارات المتأخرة

```sql
-- ===== View: الإعارات المتأخرة =====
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
JOIN lib.copies c ON c.copy_id = l.copy_id
JOIN lib.titles t ON t.title_id = c.title_id
JOIN lib.branches b ON b.branch_id = l.branch_id
JOIN lib.members m ON m.member_id = l.member_id
WHERE l.returned_on IS NULL
  AND l.due_date < CURRENT_DATE;
```

**تحقق:**
```sql
SELECT * FROM lib.overdue_loans;
```

### الخطوة 6: الـ Materialized View — إحصائيات الفروع

```sql
-- ===== Materialized View: إحصائيات كل فرع =====
-- يُحدَّث يدوياً بـ REFRESH. أسرع من View عادي للتقارير
CREATE MATERIALIZED VIEW lib.branch_statistics AS
SELECT
    b.branch_id,
    b.name AS branch_name,
    (SELECT count(*) FROM lib.copies c
     WHERE c.branch_id = b.branch_id) AS total_copies,
    (SELECT count(*) FROM lib.copies c
     WHERE c.branch_id = b.branch_id AND c.status = 'available') AS available_copies,
    (SELECT count(*) FROM lib.loans l
     WHERE l.branch_id = b.branch_id) AS total_loans,
    (SELECT count(*) FROM lib.loans l
     WHERE l.branch_id = b.branch_id AND l.returned_on IS NULL) AS active_loans
FROM lib.branches b;

-- لتحديث البيانات بعد تغييرات:
-- REFRESH MATERIALIZED VIEW lib.branch_statistics;
```

**الفرق بين View و Materialized View:**
- **View**: استعلام مُخزَّن. كل مرة تقرئينه، يُنفَّذ الاستعلام من جديد. دائماً محدّث لكن أبطأ.
- **Materialized View**: نتيجة مُخزَّنة كجدول. سريع جداً لكن يحتاج `REFRESH` يدوي للتحديث.

**تحقق:**
```sql
SELECT * FROM lib.branch_statistics;
```

### الخطوة 7: إنشاء ملف الأمان `13_library_security.sql`

```sql
-- ============================================================================
-- Library Network — Security Model
-- Depends on: 10, 11, 12 files
-- ============================================================================

-- ===== إنشاء الأدوار =====
-- DO block يمنع الخطأ إذا كان الدور موجوداً مسبقاً
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'lib_reader') THEN
        CREATE ROLE lib_reader NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'lib_staff') THEN
        CREATE ROLE lib_staff NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'lib_admin') THEN
        CREATE ROLE lib_admin NOLOGIN;
    END IF;
END $$;

-- ===== الصلاحيات =====

-- lib_reader: قراءة فقط (للتطبيقات العامة، كالبحث في الكاتالوغ)
GRANT USAGE ON SCHEMA lib TO lib_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA lib TO lib_reader;

-- lib_staff: القراءة + إدارة الإعارات والنسخ والغرامات
GRANT USAGE ON SCHEMA lib TO lib_staff;
GRANT SELECT ON ALL TABLES IN SCHEMA lib TO lib_staff;
GRANT INSERT, UPDATE ON lib.loans TO lib_staff;
GRANT INSERT, UPDATE ON lib.fines TO lib_staff;
GRANT UPDATE (status) ON lib.copies TO lib_staff;

-- lib_admin: كل الصلاحيات (للمديرين)
GRANT USAGE ON SCHEMA lib TO lib_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA lib TO lib_admin;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA lib TO lib_admin;

-- ===== Row-Level Security على جدول الإعارات =====
-- كل موظف يرى فقط إعارات فرعه (عبر متغير الجلسة app.current_branch_id)

ALTER TABLE lib.loans ENABLE ROW LEVEL SECURITY;

-- السياسة: الموظفون يرون فقط إعارات فرعهم
CREATE POLICY staff_own_branch ON lib.loans
    FOR ALL
    TO lib_staff
    USING (branch_id = current_setting('app.current_branch_id', true)::INT);

-- المدير يرى كل شيء
CREATE POLICY admin_all ON lib.loans
    FOR ALL
    TO lib_admin
    USING (true);

-- المالك (student) يتجاوز RLS
-- هذا لأن student هو SUPERUSER أو مالك الجدول
ALTER TABLE lib.loans FORCE ROW LEVEL SECURITY;
```

**كيف يعمل RLS عملياً:**
```sql
-- لاختبار RLS، أنشئي مستخدماً تجريبياً
CREATE USER staff_user1 PASSWORD 'test123';
GRANT lib_staff TO staff_user1;

-- في جلسة staff_user1:
-- SET app.current_branch_id = '1';
-- SELECT * FROM lib.loans;  -- يرى فقط إعارات الفرع 1
```

**ملاحظة:** `current_setting('app.current_branch_id', true)` — المعامل `true` يعني "لا تُصدر خطأ إذا لم يكن المتغير معرّفاً" (يُرجع NULL).

---

## 5. شكل الملفات النهائية

### `12_library_logic.sql` يحتوي:
1. `lib.calculate_fine(INT) → NUMERIC`
2. `lib.available_copies(INT, INT) → INT`
3. `lib.trg_loan_copy_status()` + trigger `loan_copy_status`
4. `lib.checkout_book(INT, INT)` procedure
5. `lib.overdue_loans` view
6. `lib.branch_statistics` materialized view

### `13_library_security.sql` يحتوي:
1. 3 أدوار: `lib_reader`, `lib_staff`, `lib_admin`
2. `GRANT`/`REVOKE` لكل دور
3. RLS على `lib.loans` مع سياستين

---

## 6. الملفات المعنية

| ملف | الغرض | هل تعدّله؟ |
|-----|--------|-----------|
| `postgres/initdb/10_library_schema.sql` | الجداول (من Nouha) | لا — قراءة فقط |
| `postgres/initdb/11_library_seed.sql` | البيانات المرجعية (من Nouha) | لا — قراءة فقط |
| `postgres/initdb/12_library_logic.sql` | الدوال والـ views | نعم — أنشئيه |
| `postgres/initdb/13_library_security.sql` | الأمان | نعم — أنشئيه |

---

## 7. ما الذي يجب تسليمه؟

1. **`postgres/initdb/12_library_logic.sql`** — 2 functions + 1 trigger + 1 procedure + 2 views
2. **`postgres/initdb/13_library_security.sql`** — 3 roles + GRANT/REVOKE + RLS
3. **التحقق:** كل الأوامر تعمل بعد `docker compose down -v && docker compose --profile sql up -d`

---

## 8. أخطاء يجب تجنبها

- **لا تكتبي `UPDATE copies` داخل الـ procedure** — الـ trigger يفعل ذلك تلقائياً عند INSERT في loans. تكرار التحديث سيسبب مشاكل
- **لا تنسي `FOR UPDATE` في الـ procedure** — بدونه، الإعارة ليست آمنة ضد التنافس وستفقدين نقاطاً مهمة
- **لا تستعملي `SECURITY DEFINER` على الدوال بدون سبب** — هذا يجعل الدالة تعمل بصلاحيات مالكها وليس المستدعي
- **لا تنسي `ENABLE ROW LEVEL SECURITY`** — بدونه، السياسات (policies) لا تعمل حتى لو كتبتِها
- **انتبهي لترتيب الملفات** — `12_*.sql` يجب أن يُنفَّذ بعد `11_*.sql`. الترقيم يضمن الترتيب الأبجدي الصحيح

---

## 9. للمساعدة

- **ابدئي بالدوال** (`calculate_fine` و `available_copies`) — أبسط شيء وتستطيعين اختبارهما فوراً
- **الـ trigger هو جزئان**: الدالة أولاً، ثم `CREATE TRIGGER`. لا تنسي الجزء الثاني
- **لاختبار الـ procedure في جلستين متوازيتين**: افتحي نافذتي terminal، كل واحدة `docker exec -it advdb-postgres psql -U student -d advdb`، ثم:
  - النافذة 1: `BEGIN; CALL lib.checkout_book(1, 14);` (لا تعملي COMMIT بعد)
  - النافذة 2: `CALL lib.checkout_book(2, 14);` ← يجب أن تنتظر!
  - النافذة 1: `COMMIT;`
  - النافذة 2: ← يجب أن تفشل (Copy is not available)

</div>
