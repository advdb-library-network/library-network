// ============================================================================
// Library Network — MongoDB Book Catalog
// Component B: Document model for the book catalog
//
// Why MongoDB for the Library Catalog?

//**1. Access Pattern**

//The library catalog is a read-heavy application. When users search for a book, they usually want to see all its information at once: title, authors, editions, subjects, and reviews.

//In PostgreSQL, retrieving all this information may require JOIN operations across 5–6 tables (titles, title_authors, authors, editions, subjects, and reviews).

//In MongoDB, this information can be stored in a single document, allowing the application to retrieve the book and its related information with one database read.

//**2. Why MongoDB Is a Good Choice Here**

//- **Naturally nested data:** Authors, editions, subjects, and reviews are closely related to a book and are usually retrieved together rather than accessed independently.
//- **Flexible schema:** Different types of books can have different attributes. For example, a medical book may have a `medical_specialty` field, while a computer science book may contain different specialized fields. MongoDB supports this flexibility without requiring a large number of nullable columns.
//- **Built-in support for arrays and embedded documents:** Fields such as `tags`, `subjects`, and `reviews` can contain arrays and nested objects. MongoDB handles these structures directly without requiring separate tables.

//**3. What We Lose by Staying with PostgreSQL**

//- Multiple JOIN operations may make complex catalog queries more complicated.
//- Adding new fields may require schema changes, such as `ALTER TABLE`.
//- Handling nested arrays and objects may require PostgreSQL features such as `JSONB` or `UNNEST()`, which can make queries more complex.

//**4. What We Lose by Moving to MongoDB**

//- **No traditional foreign-key constraints:** MongoDB does not provide relational foreign keys in the same way as PostgreSQL. Relationships between books and loans must be managed at the application level or through other database mechanisms.
//- **Transaction differences:** MongoDB supports multi-document ACID transactions, but PostgreSQL offers a more mature relational transaction model and stronger relational integrity features.
//- **Data duplication (denormalization):** Some information may be duplicated. For example, branch names in `available_at` and statistics such as `total_loans` may be stored as snapshots derived from the original PostgreSQL tables.

//**Conclusion**

//MongoDB is a suitable choice for the library catalog because its document-oriented structure matches the way catalog information is accessed. It allows related book information to be stored together, simplifies read operations, and provides flexibility for different book types. However, PostgreSQL remains useful for managing relational data and maintaining relationships such as loans and library branches.
// ============================================================================

db = db.getSiblingDB("library");

db.catalog.drop();

db.catalog.insertMany([
    {
        _id: 1,
        title: "Fundamentals of Database Systems",
        isbn: "978-0-13-497067-7",
        authors: [
            { name: "Ramez Elmasri", nationality: "American" },
            { name: "Shamkant Navathe", nationality: "American" }
        ],
        category: "Informatique",
        tags: ["database", "SQL", "relational", "normalization", "ER model"],
        subjects: [
            { name: "Database Systems", subtopics: ["Relational Model", "SQL", "Normalization"] },
            { name: "Software Engineering", subtopics: ["Data Modeling", "ER Diagrams"] }
        ],
        publisher: "Pearson",
        publication_year: 2015,
        language: "en",
        editions: [
            { number: 7, year: 2015, pages: 1200, format: "hardcover" },
            { number: 6, year: 2010, pages: 1100, format: "paperback" }
        ],
        reviews: [
            { reviewer: "Ahmed K.", rating: 5, comment: "Meilleure référence en BDD", date: new Date("2024-03-15") },
            { reviewer: "Sara M.", rating: 4, comment: "Très complet mais dense", date: new Date("2024-05-20") },
            { reviewer: "Karim L.", rating: 5, comment: "Indispensable", date: new Date("2024-08-10") }
        ],
        description: "The comprehensive introduction to database systems covering relational model, SQL, normalization, and transaction processing",
        page_count: 1200,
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
        subjects: [
            { name: "Database Systems", subtopics: ["Transactions", "Concurrency Control", "Recovery"] },
            { name: "Distributed Systems", subtopics: ["Replication", "Distributed Queries"] }
        ],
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
        subjects: [
            { name: "Algorithms", subtopics: ["Sorting", "Graph Algorithms", "Dynamic Programming"] },
            { name: "Complexity Theory", subtopics: ["Big-O", "NP-Completeness"] }
        ],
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
        subjects: [
            { name: "Operating Systems", subtopics: ["Linux", "Unix", "Shell Scripting"] }
        ],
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
        subjects: [
            { name: "Programming Languages", subtopics: ["Java", "Object-Oriented Programming"] },
            { name: "Software Engineering", subtopics: ["Design Patterns", "Testing"] }
        ],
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
        subjects: [
            { name: "Computer Networks", subtopics: ["TCP/IP", "Routing", "Transport Layer"] },
            { name: "Network Security", subtopics: ["Encryption", "Firewalls"] }
        ],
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
        subjects: [
            { name: "Linear Algebra", subtopics: ["Matrices", "Vector Spaces", "Eigenvalues"] }
        ],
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
        subjects: [
            { name: "French Literature", subtopics: ["20th Century Novel", "Existentialism"] },
            { name: "Philosophy", subtopics: ["Absurdism", "Ethics"] }
        ],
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
        subjects: [
            { name: "Algerian Literature", subtopics: ["National Identity", "Revolution"] },
            { name: "Francophone Literature", subtopics: ["Postcolonial Novel"] }
        ],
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
        subjects: [
            { name: "Human Anatomy", subtopics: ["Descriptive Anatomy", "Topographic Anatomy"] },
            { name: "Medical Sciences", subtopics: ["Histology", "Embryology"] }
        ],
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
        medical_specialty: "Anatomie descriptive",
        requires_lab_access: true,
        description: "Ouvrage de référence en anatomie humaine pour les étudiants en médecine",
        page_count: 672,
        available_at: ["Médiathèque Alger", "Bibliothèque Annaba"],
        total_loans: 312
    }
]);


const categories = ["Informatique", "Mathématiques", "Physique", "Littérature",
                     "Histoire", "Médecine", "Droit", "Économie", "Chimie", "Biologie"];
const publishers = ["Dunod", "Eyrolles", "Pearson", "OPU", "Casbah Éditions",
                     "Gallimard", "Seuil", "De Boeck", "Elsevier", "Springer"];
const languages = ["fr", "fr", "fr", "en", "ar"];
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

const subjectsByCategory = {
    "Informatique":   [{ name: "Computer Science", subtopics: ["Programming", "Algorithms"] },
                       { name: "Information Systems", subtopics: ["Databases", "Networks"] }],
    "Mathématiques":  [{ name: "Pure Mathematics", subtopics: ["Algebra", "Analysis"] },
                       { name: "Applied Mathematics", subtopics: ["Statistics", "Optimization"] }],
    "Physique":       [{ name: "Classical Physics", subtopics: ["Mechanics", "Thermodynamics"] },
                       { name: "Modern Physics", subtopics: ["Quantum", "Relativity"] }],
    "Littérature":    [{ name: "Fiction", subtopics: ["Novel", "Short Stories"] },
                       { name: "Literary Studies", subtopics: ["Criticism", "Theory"] }],
    "Histoire":       [{ name: "World History", subtopics: ["Ancient", "Modern"] },
                       { name: "Regional History", subtopics: ["North Africa", "Mediterranean"] }],
    "Médecine":       [{ name: "Clinical Medicine", subtopics: ["Diagnosis", "Treatment"] },
                       { name: "Basic Sciences", subtopics: ["Anatomy", "Physiology"] }],
    "Droit":          [{ name: "Public Law", subtopics: ["Constitutional", "Administrative"] },
                       { name: "Private Law", subtopics: ["Civil", "Commercial"] }],
    "Économie":       [{ name: "Microeconomics", subtopics: ["Markets", "Game Theory"] },
                       { name: "Macroeconomics", subtopics: ["Growth", "Monetary Policy"] }],
    "Chimie":         [{ name: "General Chemistry", subtopics: ["Organic", "Inorganic"] },
                       { name: "Applied Chemistry", subtopics: ["Biochemistry", "Materials"] }],
    "Biologie":       [{ name: "Cell Biology", subtopics: ["Genetics", "Molecular"] },
                       { name: "Ecology", subtopics: ["Ecosystems", "Conservation"] }]
};

const titlePrefixes = {
    "Informatique":   ["Introduction à", "Cours de", "Pratique de", "Fondements de", "Avancées en"],
    "Mathématiques":  ["Éléments de", "Cours de", "Exercices de", "Précis de", "Analyse et"],
    "Physique":       ["Physique:", "Cours de", "Travaux pratiques de", "Éléments de", "Fondements de"],
    "Littérature":    ["Anthologie de", "Études sur", "Lecture de", "Introduction à", "Recueil de"],
    "Histoire":       ["Histoire de", "Chroniques de", "Mémoires de", "Introduction à l histoire de", "Études sur"],
    "Médecine":       ["Traité de", "Manuel de", "Atlas de", "Précis de", "Guide de"],
    "Droit":          ["Droit", "Manuel de", "Code de", "Principes de", "Introduction au"],
    "Économie":       ["Économie:", "Principes de", "Manuel de", "Introduction à", "Analyse"],
    "Chimie":         ["Chimie", "Cours de", "Travaux pratiques de", "Éléments de", "Précis de"],
    "Biologie":       ["Biologie", "Cours de", "Atlas de", "Éléments de", "Introduction à la"]
};
const topicWords = {
    "Informatique":   ["programmation", "bases de données", "réseaux", "systèmes", "algorithmique", "intelligence artificielle"],
    "Mathématiques":  ["algèbre", "analyse", "probabilités", "géométrie", "topologie", "arithmétique"],
    "Physique":       ["mécanique", "optique", "électromagnétisme", "thermodynamique", "physique quantique"],
    "Littérature":    ["la littérature française", "la poésie arabe", "le roman algérien", "la nouvelle", "le théâtre"],
    "Histoire":       ["l Algérie", "le Maghreb", "la Méditerranée", "l Antiquité", "l époque moderne"],
    "Médecine":       ["anatomie", "physiologie", "pharmacologie", "pathologie", "chirurgie"],
    "Droit":          ["constitutionnel", "pénal", "civil", "commercial", "international"],
    "Économie":       ["microéconomie", "macroéconomie", "finance", "comptabilité", "gestion"],
    "Chimie":         ["organique", "inorganique", "analytique", "physique", "biochimie"],
    "Biologie":       ["cellulaire", "moléculaire", "génétique", "écologie", "microbiologie"]
};

let bulk = [];
for (let i = 11; i <= 10010; i++) {
    let cat = categories[Math.floor(Math.random() * categories.length)];
    let pub = publishers[Math.floor(Math.random() * publishers.length)];
    let lang = languages[Math.floor(Math.random() * languages.length)];
    let year = 1990 + Math.floor(Math.random() * 36);
    let pages = 100 + Math.floor(Math.random() * 1200);

    let prefixes = titlePrefixes[cat];
    let topics = topicWords[cat];
    let title = prefixes[Math.floor(Math.random() * prefixes.length)] + " "
              + topics[Math.floor(Math.random() * topics.length)];

    let isbnSuffix = String(i).padStart(5, '0');
    let isbn = "978-0-" + isbnSuffix.slice(0,2) + "-" + isbnSuffix.slice(2) + "000-" + (i % 10);

    let numTags = 2 + Math.floor(Math.random() * 4);
    let tags = [];
    for (let t = 0; t < numTags; t++) {
        let tag = tagPool[Math.floor(Math.random() * tagPool.length)];
        if (!tags.includes(tag)) tags.push(tag);
    }

    let catSubjects = subjectsByCategory[cat];
    let numSubjects = 1 + Math.floor(Math.random() * catSubjects.length);
    let subjects = catSubjects.slice(0, numSubjects);

    let numAuthors = 1 + Math.floor(Math.random() * 3);
    let authors = [];
    for (let a = 0; a < numAuthors; a++) {
        authors.push({
            name: firstNames[Math.floor(Math.random() * firstNames.length)] + " "
                + lastNames[Math.floor(Math.random() * lastNames.length)],
            nationality: ["Algerian", "French", "American", "British"][Math.floor(Math.random() * 4)]
        });
    }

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

    let numBranches = 1 + Math.floor(Math.random() * 3);
    let avail = [];
    for (let b = 0; b < numBranches; b++) {
        let br = branches[Math.floor(Math.random() * branches.length)];
        if (!avail.includes(br)) avail.push(br);
    }

    let doc = {
        _id: i,
        title: title,
        isbn: isbn,
        authors: authors,
        category: cat,
        tags: tags,
        subjects: subjects,
        publisher: pub,
        publication_year: year,
        language: lang,
        editions: [{ number: 1, year: year, pages: pages, format: formats[Math.floor(Math.random() * formats.length)] }],
        reviews: reviews,
        description: "Ouvrage de " + cat.toLowerCase() + " publié par " + pub,
        page_count: pages,
        available_at: avail,
        total_loans: Math.floor(Math.random() * 500)
    };

    bulk.push(doc);

    if (bulk.length === 1000) {
        db.catalog.insertMany(bulk);
        bulk = [];
    }
}
if (bulk.length > 0) db.catalog.insertMany(bulk);

db.catalog.createIndex({ category: 1 });
db.catalog.createIndex({ tags: 1 });
db.catalog.createIndex({ "authors.name": 1 });
db.catalog.createIndex({ "subjects.name": 1 });
db.catalog.createIndex({ publication_year: 1 });
db.catalog.createIndex({ total_loans: -1 });

print("Catalog loaded: " + db.catalog.countDocuments() + " documents");
print("Indexes: " + JSON.stringify(db.catalog.getIndexes().map(i => i.name)));
