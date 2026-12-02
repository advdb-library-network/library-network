// ============================================================================
// Library Network — MongoDB Catalog Queries
// Component B: 5+ meaningful queries including aggregation
//
// ============================================================================

db = db.getSiblingDB("library");

print("\n========== Query 1: Search for Books by a Specific Author ==========");
printjson(
    db.catalog.find(
        { "authors.name": /Elmasri/i },
        { title: 1, authors: 1, publication_year: 1 }
    ).toArray()
);

print("\n========== Query 2: Search for Books by a Specific Keyword ==========");
printjson(
    db.catalog.find(
        { tags: "database" },
        { title: 1, tags: 1, category: 1 }
    ).limit(10).toArray()
);

print("\n========== Query 3: Search for Books by Subject ==========");
printjson(
    db.catalog.find(
        { "subjects.name": "Database Systems" },
        { title: 1, subjects: 1, authors: 1 }
    ).toArray()
);

print("\n========== Query 4: Recent Highly Rated Books in a Specific Category ==========");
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

print("\n========== Query 5: Books Available at a Specific Branch with Specific Tags ==========");
printjson(
    db.catalog.find(
        {
            available_at: "Bibliothèque Centrale",
            tags: { $in: ["database", "SQL"] }
        },
        { title: 1, tags: 1, available_at: 1 }
    ).toArray()
);

print("\n========== Query 6 (Aggregation): Average Rating by Category ==========");
printjson(
    db.catalog.aggregate([
        { $match: { "reviews.0": { $exists: true } } },
        { $unwind: "$reviews" },
        { $group: {
            _id: "$category",
            avg_rating: { $avg: "$reviews.rating" },
            total_reviews: { $sum: 1 },
            total_books: { $addToSet: "$_id" }
        }},
        { $project: {
            _id: 0,
            category: "$_id",
            avg_rating: { $round: ["$avg_rating", 2] },
            total_reviews: 1,
            unique_books: { $size: "$total_books" }
        }},
        { $sort: { avg_rating: -1 } }
    ]).toArray()
);

print("\n========== Query 7 (Aggregation): Top 5 Most Borrowed Books with Their Authors ==========");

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

print("\n========== Query 8: Books with Multiple Editions (More Than One) ==========");
printjson(
    db.catalog.find(
        { $expr: { $gt: [{ $size: "$editions" }, 1] } },
        { title: 1, editions: 1 }
    ).limit(10).toArray()
);

print("\n========== General Statistics ==========");print("Total documents: " + db.catalog.countDocuments());
print("Categories: " + JSON.stringify(db.catalog.distinct("category")));
print("Languages: " + JSON.stringify(db.catalog.distinct("language")));
print("Subjects: " + JSON.stringify(db.catalog.distinct("subjects.name")));
 



