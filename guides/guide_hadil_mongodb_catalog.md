<div dir="rtl" lang="ar">

# دليل العمل — Hadil
## MongoDB: كاتالوغ الكتب كمستندات

**المشروع النهائي — Polyglot Persistence Capstone**
**التاريخ:** 01/12/2026

---

## 1. ما هي مهمتك؟

مهمتك هي بناء **Component B** من المشروع: تمثيل كاتالوغ الكتب في MongoDB كمستندات (documents) بدل جداول علائقية. ستصممين نموذج المستندات، وتكتبين بيانات أولية، و5+ استعلامات ذات معنى (من بينها aggregation pipeline واحد على الأقل)، وفقرة تبرير نصف صفحة.

**المفتاح:** النموذج يجب أن يكون **أصلياً** (native) — ليس نسخة من جداول PostgreSQL! الهدف هو إظهار أين MongoDB **أفضل** من PostgreSQL.

**المدخلات:** معرفة بالمجال من schema Nouha (ما هي الكتب والمؤلفون والتصنيفات)
**المخرجات:**
- `mongo/catalog_seed.js` — نموذج المستند + بيانات أولية (~50 مستند يدوي + توليد تلقائي)
- `mongo/catalog_queries.js` — 5+ استعلامات مع شرح

**التحقق:**
```bash
docker compose --profile doc up -d
docker exec -i advdb-mongo mongosh -u student -p student < mongo/catalog_seed.js
docker exec -i advdb-mongo mongosh -u student -p student < mongo/catalog_queries.js
```

---

## 2. لماذا هذا مهم؟

المشروع يطلب إثبات أنك تعرفين **متى** تستعملين NoSQL و**لماذا**. ليس كل البيانات تناسب الجداول العلائقية.

كاتالوغ المكتبة مثال ممتاز: كتاب واحد له عدة مؤلفين، عدة طبعات (editions) لكل منها بيانات مختلفة، ومراجعات (reviews) من القراء. في PostgreSQL، هذا يحتاج 4-5 جداول مع JOINs. في MongoDB، كل هذا مستند واحد — تقرئيه دفعة واحدة بدون أي JOIN.

في الدفاع سيسألونك: "لماذا MongoDB وليس PostgreSQL لهذا الجزء؟ ما الذي نخسره بالبقاء في PostgreSQL؟ وما الذي نخسره بالانتقال إلى MongoDB؟"

---

## 3. أساسيات MongoDB

### المستند (Document)
بدل صف في جدول، MongoDB تخزّن **مستندات JSON** (بالضبط BSON). كل مستند يمكن أن يكون مختلفاً عن الآخر — لا يوجد schema ثابت.

### المجموعة (Collection)
مجموعة من المستندات — مثل "جدول" لكن بدون أعمدة ثابتة.

### التضمين (Embedding) vs المرجع (Referencing)
- **التضمين**: وضع البيانات داخل المستند (مثل authors داخل مستند الكتاب). مناسب عندما البيانات تُقرأ معاً دائماً.
- **المرجع**: تخزين `_id` فقط والإشارة لمستند آخر. مناسب عندما البيانات مستقلة.

في كاتالوغنا: **نضمّن** المؤلفين والطبعات والمراجعات داخل مستند الكتاب لأنها تُقرأ معاً دائماً.

### Aggregation Pipeline
سلسلة من المراحل (stages) تعالج المستندات واحدة تلو الأخرى. مثل أنبوب: كل مرحلة تأخذ المخرج السابق وتحوّله.
- `$match`: تصفية (مثل WHERE)
- `$group`: تجميع (مثل GROUP BY)
- `$sort`: ترتيب
- `$unwind`: تفكيك مصفوفة إلى مستندات منفصلة
- `$project`: اختيار حقول (مثل SELECT)

---

## 4. خطوات العمل

### الخطوة 0: تشغيل MongoDB

```bash
cd /home/naho-chan/Desktop/AI/BDA/advdb-lab
mkdir -p mongo
docker compose --profile doc up -d

# انتظري قليلاً ثم تحققي:
docker exec advdb-mongo mongosh -u student -p student --eval "db.adminCommand('ping')"
```

### الخطوة 1: تصميم نموذج المستند

أنشئي الملف `mongo/catalog_seed.js`. ابدئي بشرح النموذج:

```javascript
// ============================================================================
// Library Network — MongoDB Book Catalog
// Component B: Document model for the book catalog
//
// لماذا MongoDB؟
// كاتالوغ الكتب فيه بيانات متداخلة (مؤلفون، طبعات، مراجعات)
// وكل كتاب قد يكون له حقول مختلفة. المستند الواحد يجمع كل شيء
// بدون الحاجة لـ JOIN.
//
// تحميل: docker exec -i advdb-mongo mongosh -u student -p student < mongo/catalog_seed.js
// ============================================================================

use library;

db.catalog.drop();

// ===== المستندات المرجعية (يدوية) =====
db.catalog.insertMany([
    {
        _id: 1,
        title: "Fundamentals of Database Systems",
        isbn: "978-0-13-497067-7",
        // المؤلفون مضمّنون — يُقرأون دائماً مع الكتاب
        authors: [
            { name: "Ramez Elmasri", nationality: "American" },
            { name: "Shamkant Navathe", nationality: "American" }
        ],
        category: "Informatique",
        tags: ["database", "SQL", "relational", "normalization", "ER model"],
        publisher: "Pearson",
        publication_year: 2015,
        language: "en",
        // الطبعات — كل طبعة لها بيانات مختلفة
        editions: [
            { number: 7, year: 2015, pages: 1200, format: "hardcover" },
            { number: 6, year: 2010, pages: 1100, format: "paperback" }
        ],
        // المراجعات — مصفوفة متغيرة الطول
        reviews: [
            { reviewer: "Ahmed K.", rating: 5, comment: "Meilleure référence en BDD", date: new Date("2024-03-15") },
            { reviewer: "Sara M.", rating: 4, comment: "Très complet mais dense", date: new Date("2024-05-20") },
            { reviewer: "Karim L.", rating: 5, comment: "Indispensable", date: new Date("2024-08-10") }
        ],
        description: "The comprehensive introduction to database systems covering relational model, SQL, normalization, and transaction processing",
        page_count: 1200,
        // بيانات ملخصة من PostgreSQL — ليست مرجعية (denormalized)
        available_at: ["Bibliothèque Centrale", "Bibliothèque Universitaire", "Médiathèque Alger"],
        total_loans: 342
    },
    {
        _id: 2,
        title: "Database System Concepts",
        isbn: "978-0-07-802215-7",
        authors: [
            { name: "Abraham Silberschatz", nationality: "American" },
            { name: "Henry Korth", nationality: "American" },
            { name: "S. Sudarshan", nationality: "Indian" }
        ],
        category: "Informatique",
        tags: ["database", "SQL", "transactions", "concurrency", "recovery"],
        publisher: "McGraw-Hill",
        publication_year: 2019,
        language: "en",
        editions: [
            { number: 7, year: 2019, pages: 1376, format: "hardcover" }
        ],
        reviews: [
            { reviewer: "Lina B.", rating: 5, comment: "Le meilleur pour les transactions", date: new Date("2024-01-20") },
            { reviewer: "Mehdi R.", rating: 4, comment: "Bien structuré", date: new Date("2024-04-15") }
        ],
        description: "Comprehensive textbook on database management with emphasis on transaction processing",
        page_count: 1376,
        available_at: ["Bibliothèque Centrale", "Bibliothèque Oran"],
        total_loans: 289
    },
    {
        _id: 3,
        title: "Introduction to Algorithms",
        isbn: "978-0-262-03384-8",
        authors: [
            { name: "Thomas Cormen", nationality: "American" },
            { name: "Charles Leiserson", nationality: "American" },
            { name: "Ronald Rivest", nationality: "American" },
            { name: "Clifford Stein", nationality: "American" }
        ],
        category: "Informatique",
        tags: ["algorithms", "data structures", "complexity", "sorting", "graphs"],
        publisher: "MIT Press",
        publication_year: 2009,
        language: "en",
        editions: [
            { number: 3, year: 2009, pages: 1312, format: "hardcover" },
            { number: 4, year: 2022, pages: 1312, format: "hardcover" }
        ],
        reviews: [
            { reviewer: "Walid S.", rating: 5, comment: "La bible des algorithmes", date: new Date("2023-11-05") }
        ],
        description: "Known as CLRS, the standard reference for algorithms courses worldwide",
        page_count: 1312,
        available_at: ["Bibliothèque Centrale", "Bibliothèque Universitaire", "Bibliothèque Oran"],
        total_loans: 456
    },
    {
        _id: 4,
        title: "Shells Linux et Unix par la pratique",
        isbn: "978-2-212-11754-2",
        authors: [
            { name: "Christophe Blaess", nationality: "French" }
        ],
        category: "Informatique",
        tags: ["linux", "shell", "scripting", "unix", "bash"],
        publisher: "Eyrolles",
        publication_year: 2008,
        language: "fr",
        editions: [
            { number: 1, year: 2008, pages: 400, format: "broché" }
        ],
        reviews: [
            { reviewer: "Nour D.", rating: 4, comment: "Pratique pour les débutants Linux", date: new Date("2024-02-28") },
            { reviewer: "Bilal T.", rating: 3, comment: "Un peu ancien mais toujours utile", date: new Date("2024-06-10") }
        ],
        description: "Guide pratique pour apprendre le scripting shell sous Linux et Unix",
        page_count: 400,
        available_at: ["Bibliothèque Centrale"],
        total_loans: 98
    },
    {
        _id: 5,
        title: "Programmer en Java",
        isbn: "978-2-212-11600-2",
        authors: [
            { name: "Claude Delannoy", nationality: "French" }
        ],
        category: "Informatique",
        tags: ["java", "OOP", "programming", "exercices"],
        publisher: "Eyrolles",
        publication_year: 2016,
        language: "fr",
        editions: [
            { number: 10, year: 2016, pages: 920, format: "broché" },
            { number: 9, year: 2014, pages: 880, format: "broché" }
        ],
        reviews: [
            { reviewer: "Imene K.", rating: 4, comment: "Excellent pour apprendre Java", date: new Date("2024-07-20") }
        ],
        description: "Cours et exercices corrigés pour apprendre la programmation Java",
        page_count: 920,
        available_at: ["Bibliothèque Universitaire", "Médiathèque Alger"],
        total_loans: 167
    },
    {
        _id: 6,
        title: "Computer Networks",
        isbn: "978-0-13-359414-0",
        authors: [
            { name: "Andrew Tanenbaum", nationality: "American" },
            { name: "David Wetherall", nationality: "American" }
        ],
        category: "Informatique",
        tags: ["networking", "TCP/IP", "protocols", "internet", "security"],
        publisher: "Pearson",
        publication_year: 2010,
        language: "en",
        editions: [
            { number: 5, year: 2010, pages: 960, format: "hardcover" }
        ],
        reviews: [
            { reviewer: "Rania M.", rating: 5, comment: "Référence incontournable en réseaux", date: new Date("2024-04-05") },
            { reviewer: "Sofiane J.", rating: 4, comment: "Complet et bien illustré", date: new Date("2024-09-12") }
        ],
        description: "Comprehensive treatment of computer networking from physical layer to applications",
        page_count: 960,
        available_at: ["Bibliothèque Centrale", "Bibliothèque Annaba"],
        total_loans: 234
    },
    {
        _id: 7,
        title: "Algèbre linéaire",
        isbn: "978-2-10-074235-6",
        authors: [
            { name: "Joseph Grifone", nationality: "French" }
        ],
        category: "Mathématiques",
        tags: ["algebra", "linear", "matrices", "vector spaces"],
        publisher: "Dunod",
        publication_year: 2018,
        language: "fr",
        editions: [
            { number: 2, year: 2018, pages: 320, format: "broché" }
        ],
        reviews: [
            { reviewer: "Yasmine B.", rating: 3, comment: "Correct mais manque d exercices", date: new Date("2024-03-01") }
        ],
        description: "Cours d algèbre linéaire pour les licences de mathématiques et informatique",
        page_count: 320,
        available_at: ["Bibliothèque Centrale", "Bibliothèque Universitaire"],
        total_loans: 145
    },
    {
        _id: 8,
        title: "L'Étranger",
        isbn: "978-2-07-036024-8",
        authors: [
            { name: "Albert Camus", nationality: "French-Algerian" }
        ],
        category: "Littérature",
        tags: ["novel", "existentialism", "Algeria", "absurd", "classic"],
        publisher: "Gallimard",
        publication_year: 1942,
        language: "fr",
        editions: [
            { number: 1, year: 1942, pages: 185, format: "broché" }
        ],
        reviews: [
            { reviewer: "Amina B.", rating: 5, comment: "Chef-d oeuvre absolu", date: new Date("2023-12-01") },
            { reviewer: "Karim M.", rating: 5, comment: "À lire et relire", date: new Date("2024-02-14") },
            { reviewer: "Lina K.", rating: 4, comment: "Court mais puissant", date: new Date("2024-06-20") }
        ],
        description: "Le roman le plus célèbre de Camus, récit de Meursault dans l Algérie coloniale",
        page_count: 185,
        available_at: ["Bibliothèque Centrale", "Médiathèque Alger", "Bibliothèque Oran"],
        total_loans: 523
    },
    {
        _id: 9,
        title: "Nedjma",
        isbn: "978-2-02-000680-5",
        authors: [
            { name: "Kateb Yacine", nationality: "Algerian" }
        ],
        category: "Littérature",
        tags: ["novel", "Algeria", "revolution", "identity", "Kabylie"],
        publisher: "Seuil",
        publication_year: 1956,
        language: "fr",
        editions: [
            { number: 1, year: 1956, pages: 256, format: "broché" }
        ],
        reviews: [
            { reviewer: "Nadia R.", rating: 5, comment: "Symbole de la littérature algérienne", date: new Date("2024-01-10") },
            { reviewer: "Farid Z.", rating: 4, comment: "Style complexe mais magnifique", date: new Date("2024-05-30") }
        ],
        description: "Roman fondateur de la littérature algérienne moderne, mêlant mythe et histoire",
        page_count: 256,
        available_at: ["Bibliothèque Centrale", "Bibliothèque Universitaire"],
        total_loans: 198
    },
    {
        _id: 10,
        title: "Anatomie humaine",
        isbn: "978-2-294-74529-1",
        authors: [
            { name: "Henri Rouvière", nationality: "French" },
            { name: "André Delmas", nationality: "French" }
        ],
        category: "Médecine",
        tags: ["anatomy", "medicine", "body", "dissection"],
        publisher: "Elsevier Masson",
        publication_year: 2017,
        language: "fr",
        editions: [
            { number: 16, year: 2017, pages: 672, format: "relié" },
            { number: 15, year: 2010, pages: 650, format: "relié" }
        ],
        reviews: [
            { reviewer: "Dr. Samira L.", rating: 5, comment: "La référence en anatomie", date: new Date("2024-04-18") }
        ],
        // حقل إضافي خاص بالكتب الطبية — هذا ممكن في MongoDB!
        medical_specialty: "Anatomie descriptive",
        requires_lab_access: true,
        description: "Ouvrage de référence en anatomie humaine pour les étudiants en médecine",
        page_count: 672,
        available_at: ["Médiathèque Alger", "Bibliothèque Annaba"],
        total_loans: 312
    }
]);

// ===== توليد مستندات إضافية (10,000 مستند) =====
// هذا يوفر حجماً كافياً للاستعلامات ذات المعنى

const categories = ["Informatique", "Mathématiques", "Physique", "Littérature",
                     "Histoire", "Médecine", "Droit", "Économie", "Chimie", "Biologie"];
const publishers = ["Dunod", "Eyrolles", "Pearson", "OPU", "Casbah Éditions",
                     "Gallimard", "Seuil", "De Boeck", "Elsevier", "Springer"];
const languages = ["fr", "fr", "fr", "en", "ar"];  // أغلب الكتب بالفرنسية
const formats = ["broché", "relié", "hardcover", "paperback"];
const tagPool = ["programming", "database", "algorithms", "AI", "machine learning",
                 "statistics", "calculus", "physics", "chemistry", "biology",
                 "history", "philosophy", "law", "economics", "management",
                 "networking", "security", "web", "mobile", "cloud",
                 "algebra", "analysis", "geometry", "probability", "optimization",
                 "novel", "poetry", "essay", "theater", "classic"];
const branches = ["Bibliothèque Centrale", "Bibliothèque Universitaire",
                   "Médiathèque Alger", "Bibliothèque Oran", "Bibliothèque Annaba"];
const firstNames = ["Mohamed", "Ahmed", "Ali", "Youssef", "Khaled",
                     "Fatima", "Amina", "Sara", "Nour", "Lina"];
const lastNames = ["Benali", "Khelifi", "Boudiaf", "Mesbah", "Rahmouni",
                    "Zeroual", "Djelloul", "Benaissa", "Hamdi", "Touati"];

let bulk = [];
for (let i = 11; i <= 10010; i++) {
    // اختيار عشوائي للتصنيف والناشر واللغة
    let cat = categories[Math.floor(Math.random() * categories.length)];
    let pub = publishers[Math.floor(Math.random() * publishers.length)];
    let lang = languages[Math.floor(Math.random() * languages.length)];
    let year = 1990 + Math.floor(Math.random() * 36);  // 1990-2025
    let pages = 100 + Math.floor(Math.random() * 1200);

    // 2-5 tags عشوائية
    let numTags = 2 + Math.floor(Math.random() * 4);
    let tags = [];
    for (let t = 0; t < numTags; t++) {
        let tag = tagPool[Math.floor(Math.random() * tagPool.length)];
        if (!tags.includes(tag)) tags.push(tag);
    }

    // 1-3 مؤلفين
    let numAuthors = 1 + Math.floor(Math.random() * 3);
    let authors = [];
    for (let a = 0; a < numAuthors; a++) {
        authors.push({
            name: firstNames[Math.floor(Math.random() * firstNames.length)] + " "
                + lastNames[Math.floor(Math.random() * lastNames.length)],
            nationality: ["Algerian", "French", "American", "British"][Math.floor(Math.random() * 4)]
        });
    }

    // 0-5 مراجعات
    let numReviews = Math.floor(Math.random() * 6);
    let reviews = [];
    for (let r = 0; r < numReviews; r++) {
        reviews.push({
            reviewer: firstNames[Math.floor(Math.random() * firstNames.length)] + " "
                    + lastNames[Math.floor(Math.random() * lastNames.length)].charAt(0) + ".",
            rating: 1 + Math.floor(Math.random() * 5),
            comment: ["Excellent", "Très bon", "Bien", "Moyen", "Utile",
                       "Recommandé", "Complet", "À lire"][Math.floor(Math.random() * 8)],
            date: new Date(2023, Math.floor(Math.random() * 12), 1 + Math.floor(Math.random() * 28))
        });
    }

    // 1-3 فروع
    let numBranches = 1 + Math.floor(Math.random() * 3);
    let avail = [];
    for (let b = 0; b < numBranches; b++) {
        let br = branches[Math.floor(Math.random() * branches.length)];
        if (!avail.includes(br)) avail.push(br);
    }

    let doc = {
        _id: i,
        title: "Book " + i + " — " + cat,
        isbn: "978-" + Math.floor(Math.random() * 9) + "-" +
              Math.floor(1000 + Math.random() * 9000) + "-" +
              Math.floor(1000 + Math.random() * 9000) + "-" +
              Math.floor(Math.random() * 10),
        authors: authors,
        category: cat,
        tags: tags,
        publisher: pub,
        publication_year: year,
        language: lang,
        editions: [{ number: 1, year: year, pages: pages, format: formats[Math.floor(Math.random() * formats.length)] }],
        reviews: reviews,
        description: "Description for book " + i,
        page_count: pages,
        available_at: avail,
        total_loans: Math.floor(Math.random() * 500)
    };

    bulk.push(doc);

    // إدراج كل 1000 مستند
    if (bulk.length === 1000) {
        db.catalog.insertMany(bulk);
        bulk = [];
    }
}
if (bulk.length > 0) db.catalog.insertMany(bulk);

// إنشاء فهارس (indexes) لتسريع الاستعلامات
db.catalog.createIndex({ category: 1 });
db.catalog.createIndex({ tags: 1 });
db.catalog.createIndex({ "authors.name": 1 });
db.catalog.createIndex({ publication_year: 1 });
db.catalog.createIndex({ total_loans: -1 });

print("Catalog loaded: " + db.catalog.countDocuments() + " documents");
print("Indexes: " + JSON.stringify(db.catalog.getIndexes().map(i => i.name)));
```

### الخطوة 2: كتابة الاستعلامات

أنشئي الملف `mongo/catalog_queries.js`:

```javascript
// ============================================================================
// Library Network — MongoDB Catalog Queries
// Component B: 5+ meaningful queries including aggregation
//
// تشغيل: docker exec -i advdb-mongo mongosh -u student -p student < mongo/catalog_queries.js
// ============================================================================

use library;

print("\n========== استعلام 1: البحث عن كتب بمؤلف معين ==========");
// استعلام متداخل (nested query) — ميزة أصلية في MongoDB
// في PostgreSQL هذا يحتاج JOIN بين titles و title_authors و authors
printjson(
    db.catalog.find(
        { "authors.name": /Elmasri/i },
        { title: 1, authors: 1, publication_year: 1 }
    ).toArray()
);

print("\n========== استعلام 2: كتب بكلمة مفتاحية محددة ==========");
// البحث في مصفوفة — MongoDB يتعامل مع المصفوفات مباشرة
printjson(
    db.catalog.find(
        { tags: "database" },
        { title: 1, tags: 1, category: 1 }
    ).limit(10).toArray()
);

print("\n========== استعلام 3: كتب حديثة ذات تقييم عالي في تصنيف معين ==========");
// استعلام مركب مع ترتيب — يظهر قوة الاستعلامات المتداخلة
printjson(
    db.catalog.find(
        {
            category: "Informatique",
            publication_year: { $gte: 2010 },
            "reviews.rating": { $gte: 4 }
        },
        { title: 1, publication_year: 1, total_loans: 1 }
    ).sort({ total_loans: -1 }).limit(10).toArray()
);

print("\n========== استعلام 4: كتب متاحة في فرع محدد مع tags معينة ==========");
// استعلام يجمع بين بحث في مصفوفتين
printjson(
    db.catalog.find(
        {
            available_at: "Bibliothèque Centrale",
            tags: { $in: ["database", "SQL"] }
        },
        { title: 1, tags: 1, available_at: 1 }
    ).toArray()
);

print("\n========== استعلام 5 (Aggregation): متوسط التقييم لكل تصنيف ==========");
// هذا هو الاستعلام الأهم — aggregation pipeline
// $unwind يفكك مصفوفة reviews إلى مستندات منفصلة
// $group يجمع حسب category ويحسب المتوسط
printjson(
    db.catalog.aggregate([
        // المرحلة 1: فقط الكتب التي لديها مراجعات
        { $match: { "reviews.0": { $exists: true } } },

        // المرحلة 2: تفكيك مصفوفة المراجعات
        // كتاب بـ 3 مراجعات يصبح 3 مستندات
        { $unwind: "$reviews" },

        // المرحلة 3: تجميع حسب التصنيف
        { $group: {
            _id: "$category",
            avg_rating: { $avg: "$reviews.rating" },
            total_reviews: { $sum: 1 },
            total_books: { $addToSet: "$_id" }
        }},

        // المرحلة 4: إضافة عدد الكتب الفريدة
        { $project: {
            _id: 0,
            category: "$_id",
            avg_rating: { $round: ["$avg_rating", 2] },
            total_reviews: 1,
            unique_books: { $size: "$total_books" }
        }},

        // المرحلة 5: ترتيب بأعلى تقييم
        { $sort: { avg_rating: -1 } }
    ]).toArray()
);

print("\n========== استعلام 6 (Aggregation): أكثر 5 كتب إعارة مع مؤلفيها ==========");
printjson(
    db.catalog.aggregate([
        { $sort: { total_loans: -1 } },
        { $limit: 5 },
        { $project: {
            title: 1,
            total_loans: 1,
            authors: "$authors.name",
            category: 1
        }}
    ]).toArray()
);

print("\n========== استعلام 7: كتب ذات عدة طبعات (أكثر من 1) ==========");
// $expr يسمح باستعمال عبارات aggregation داخل find
printjson(
    db.catalog.find(
        { $expr: { $gt: [{ $size: "$editions" }, 1] } },
        { title: 1, editions: 1 }
    ).limit(10).toArray()
);

print("\n========== الإحصائيات العامة ==========");
print("Total documents: " + db.catalog.countDocuments());
print("Categories: " + JSON.stringify(db.catalog.distinct("category")));
print("Languages: " + JSON.stringify(db.catalog.distinct("language")));
```

### الخطوة 3: كتابة التبرير (Justification)

أضيفي هذا النص في بداية `catalog_seed.js` كتعليق، أو في ملف منفصل. هذا النص يذهب أيضاً في التقرير:

> **لماذا MongoDB لكاتالوغ المكتبة؟**
>
> **نمط الوصول (Access Pattern):** البحث في الكاتالوغ هو عملية قراءة كثيفة (read-heavy). المستخدم يبحث عن كتاب ويريد رؤية كل المعلومات دفعة واحدة: العنوان، المؤلفون، الطبعات، المراجعات، الفروع المتاحة. في PostgreSQL، هذا يتطلب JOIN بين 4-5 جداول (titles, title_authors, authors, editions, reviews). في MongoDB، كل هذا مستند واحد — قراءة واحدة بدون JOIN.
>
> **لماذا MongoDB أفضل هنا:**
> 1. **البيانات متداخلة بطبيعتها** — المؤلفون والطبعات والمراجعات بيانات ثانوية تُقرأ دائماً مع الكتاب، لا تُستعمل بشكل مستقل.
> 2. **المخطط مرن** — كتاب طبي له حقل `medical_specialty`، كتاب حاسوب له حقول مختلفة. في PostgreSQL نحتاج أعمدة nullable كثيرة أو inheritance معقد.
> 3. **المصفوفات أساسية** — tags, reviews, available_at كلها مصفوفات متغيرة الطول. MongoDB يتعامل معها مباشرة بدون جداول وسيطة.
>
> **ما نخسره بالبقاء في PostgreSQL:**
> - JOINs كثيرة تبطئ الاستعلامات (4-5 جداول لكل بحث)
> - مخطط جامد: إضافة حقل جديد تتطلب ALTER TABLE
> - المصفوفات تحتاج unnest() والتعامل معها أعقد
>
> **ما نخسره بالانتقال إلى MongoDB:**
> - لا مفاتيح أجنبية (FK) — لا يمكن ربط مستند كتاب بإعارة في PostgreSQL مباشرة
> - لا معاملات (transactions) قوية كـ PostgreSQL (على الرغم من دعم MongoDB لها حديثاً)
> - تكرار بعض البيانات (denormalization) — مثل أسماء الفروع في `available_at`

---

## 5. شكل الملف النهائي

### `mongo/catalog_seed.js` ينتج:
```
library> db.catalog.countDocuments()
10010
library> db.catalog.findOne({_id: 1}).title
'Fundamentals of Database Systems'
library> db.catalog.getIndexes().length
6    // _id + 5 فهارس إضافية
```

### `mongo/catalog_queries.js` ينتج:
7 استعلامات مع نتائجها — كل استعلام مسبوق بعنوان واضح.

---

## 6. الملفات المعنية

| ملف | الغرض | هل تعدّله؟ |
|-----|--------|-----------|
| `mongo/catalog_seed.js` | نموذج المستند + البيانات + التوليد | نعم — أنشئيه |
| `mongo/catalog_queries.js` | الاستعلامات الخمسة+ | نعم — أنشئيه |
| `docker-compose.yml` | تعريف حاوية MongoDB | لا — قراءة فقط |
| `postgres/initdb/10_library_schema.sql` | مرجع لفهم المجال | لا — قراءة فقط |

---

## 7. ما الذي يجب تسليمه؟

1. **`mongo/catalog_seed.js`** — النموذج + 10 مستندات يدوية + ~10K مولّدة + فهارس
2. **`mongo/catalog_queries.js`** — 5+ استعلامات (منها aggregation واحد على الأقل)
3. **فقرة التبرير** — نصف صفحة تشرح لماذا MongoDB (ستُضاف للتقرير)
4. **التحقق:** الأمران أعلاه يعملان بدون أخطاء

---

## 8. أخطاء يجب تجنبها

- **لا تنسخي جداول PostgreSQL كما هي** — المشروع يقول صراحة "not a copy-paste of your SQL tables". الهدف هو نموذج مستندات أصلي مع تضمين (embedding)
- **لا تستعملي `$lookup`** (الـ JOIN في MongoDB) — الهدف هو إظهار أن التضمين يغني عن JOIN. إذا احتجتِ lookup، النموذج خاطئ
- **لا تنسي aggregation** — المشروع يطلب صراحة "at least one aggregation". استعلام 5 يلبي هذا الشرط
- **لا تتركي المستندات بدون فهارس** — بدون فهارس، MongoDB يعمل full collection scan وهذا بطيء مع 10K مستند
- **تأكدي أن `use library;`** موجود في بداية كل ملف — بدونه، MongoDB يستعمل قاعدة بيانات خاطئة

---

## 9. للمساعدة

- **ابدئي بالمستندات اليدوية** — اكتبي 10 مستندات حقيقية أولاً وافهمي البنية، ثم أضيفي حلقة التوليد
- **لاختبار استعلام بسرعة:** `docker exec -it advdb-mongo mongosh -u student -p student` ثم `use library` واكتبي الاستعلام مباشرة
- **إذا واجهتِ خطأ `authentication failed`:** تأكدي من `-u student -p student`
- **إذا لم تظهر بيانات:** تأكدي أن `catalog_seed.js` تم تحميله بنجاح (يجب أن يطبع "Catalog loaded: 10010 documents")

</div>
