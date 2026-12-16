// ============================================================================
// Library Network — Component C (MongoDB)
// File: catalog_performance.js
// Catalog Performance Analysis
// ============================================================================

db = db.getSiblingDB("library");


// ============================================================================
// Helper Function: Print Query Performance
// ============================================================================

function printPerformance(label, result) {
    print("\n===== " + label + " =====");

    const stats = result.executionStats;
    const plan = result.queryPlanner.winningPlan;

    printjson({
        winningPlan: plan,
        nReturned: stats.nReturned,
        totalDocsExamined: stats.totalDocsExamined,
        totalKeysExamined: stats.totalKeysExamined,
        executionTimeMillis: stats.executionTimeMillis
    });
}


// ============================================================================
// QUERY 1: Category Search
// Compare IXSCAN vs COLLSCAN
// ============================================================================

// With Index
var q1_with = db.catalog
    .find({ category: "Informatique" })
    .explain("executionStats");

printPerformance("QUERY 1 - Category WITH Index", q1_with);
// RESULT WITH INDEX:
// stage: FETCH (using IXSCAN)
// nReturned: 1049
// totalDocsExamined: 1049
// totalKeysExamined: 1049
// executionTimeMillis: 26

// Without Index (Force Collection Scan)
var q1_without = db.catalog
    .find({ category: "Informatique" })
    .hint({ $natural: 1 })
    .explain("executionStats");

printPerformance("QUERY 1 - Category WITHOUT Index", q1_without);
// RESULT WITHOUT INDEX:
// stage: COLLSCAN
// nReturned: 1049
// totalDocsExamined: 10010
// totalKeysExamined: 0
// executionTimeMillis: 15


// ============================================================================
// QUERY 2: Tags Search
// Compare IXSCAN vs COLLSCAN
// ============================================================================

// With Index
var q2_with = db.catalog
    .find({ tags: "database" })
    .explain("executionStats");

printPerformance("QUERY 2 - Tags WITH Index", q2_with);
// RESULT WITH INDEX:
// stage: FETCH (using IXSCAN)
// nReturned: 1171
// totalDocsExamined: 1171
// totalKeysExamined: 1171
// executionTimeMillis: 10

// Without Index
var q2_without = db.catalog
    .find({ tags: "database" })
    .hint({ $natural: 1 })
    .explain("executionStats");

printPerformance("QUERY 2 - Tags WITHOUT Index", q2_without);
// RESULT WITHOUT INDEX:
// stage: COLLSCAN
// nReturned: 1171
// totalDocsExamined: 10010
// totalKeysExamined: 0
// executionTimeMillis: 21

// ============================================================================
// QUERY 3: Compound Query
// Category + Publication Year + Review Rating
// ============================================================================

var compoundFilter = {
    category: "Informatique",
    publication_year: { $gte: 2015 },
    "reviews.rating": { $gte: 4 }
};


// Before Compound Index (Force COLLSCAN)
var q3_before = db.catalog
    .find(compoundFilter)
    .hint({ $natural: 1 })
    .explain("executionStats");

printPerformance("QUERY 3 - BEFORE Compound Index", q3_before);
// RESULT BEFORE INDEX:
// stage: COLLSCAN
// nReturned: 186
// totalDocsExamined: 10010
// totalKeysExamined: 0
// executionTimeMillis: 8
// Create Compound Index

db.catalog.createIndex({
    category: 1,
    publication_year: -1
});


// After Compound Index
var q3_after = db.catalog
    .find(compoundFilter)
    .explain("executionStats");

printPerformance("QUERY 3 - AFTER Compound Index", q3_after);
// RESULT AFTER INDEX:
// stage: FETCH (using IXSCAN)
// nReturned: 186
// totalDocsExamined: 298
// totalKeysExamined: 298
// executionTimeMillis: 13

// ============================================================================
// QUERY 4: Aggregation Pipeline
// Average Rating by Category
// ============================================================================

print("\n===== QUERY 4 - Aggregation Pipeline =====");

var q4 = db.catalog.explain("executionStats").aggregate([
    {
        $match: {
            "reviews.0": { $exists: true }
        }
    },
    {
        $unwind: "$reviews"
    },
    {
        $group: {
            _id: "$category",
            avg_rating: { $avg: "$reviews.rating" },
            total_reviews: { $sum: 1 }
        }
    },
    {
        $sort: {
            avg_rating: -1
        }
    }
]);

printjson(q4);
// RESULT:
// Initial stage: COLLSCAN
// Initial nReturned: 8389
// totalDocsExamined: 10010
// totalKeysExamined: 0
// executionTimeMillis: 92
// After $unwind: 24881 documents
// After $group: 10 categories
// After $sort: 10 categories
// usedDisk: false
// spills: 0

// ============================================================================
// QUERY 5: Covered Query
// Answering the Query Using Only the Index
// ============================================================================

// Create Covering Index
db.catalog.createIndex({
    category: 1,
    title: 1,
    publication_year: 1
});


// Covered Query
var q5_covered = db.catalog.find(
    { category: "Informatique" },
    {
        _id: 0,
        title: 1,
        publication_year: 1
    }
).explain("executionStats");

printPerformance("QUERY 5 - Covered Query", q5_covered);

// RESULT — COVERED QUERY:
// stage: PROJECTION_COVERED -> IXSCAN (no FETCH)
// nReturned: 1049
// totalDocsExamined: 0
// totalKeysExamined: 1049
// executionTimeMillis: 7

// Without Excluding _id
var q5_not_covered = db.catalog.find(
    { category: "Informatique" },
    {
        title: 1,
        publication_year: 1
    }
).explain("executionStats");

printPerformance("QUERY 5 - Without Excluding _id", q5_not_covered);

// RESULT — NON-COVERED QUERY:
// stage: PROJECTION_SIMPLE -> FETCH -> IXSCAN
// nReturned: 1049
// totalDocsExamined: 1049
// totalKeysExamined: 1049
// executionTimeMillis: 6

// ============================================================================
// END OF PERFORMANCE ANALYSIS
// ============================================================================

print("\n===== PERFORMANCE ANALYSIS COMPLETED =====");