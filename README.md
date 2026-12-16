# Library Network — Polyglot Persistence Capstone

Advanced Databases (UEF11) · Université Constantine 2 · 2026/2027

A library management system built on a **PostgreSQL object-relational core** (Component A), extended with **MongoDB** for the book catalog (Component B), and measured for performance (Component C).

## Team

- Nouha — Schema & data foundation
- Malak — PL/pgSQL logic & security model
- Hadil — MongoDB catalog

## Quick start

```bash
# Start PostgreSQL (Component A)
docker compose --profile sql up -d

# Start PostgreSQL + MongoDB (Components A + B)
docker compose --profile sql --profile doc up -d

# Load MongoDB catalog
docker exec -i library-mongo mongosh -u student -p student < mongo/catalog_seed.js

# Run MongoDB queries
docker exec -i library-mongo mongosh -u student -p student < mongo/catalog_queries.js

# Connect to PostgreSQL
docker exec -it library-postgres psql -U student -d library

# Run performance tests (Component C) — shows before/after index comparison
docker cp postgres/performance/14_performance_schema.sql library-postgres:/tmp/
docker exec library-postgres psql -U student -d library -f /tmp/14_performance_schema.sql

# Full rebuild from scratch
docker compose down -v
docker compose --profile sql --profile doc up -d
```

## Credentials

| Service    | User      | Password    | Database / DB |
|------------|-----------|-------------|---------------|
| PostgreSQL | `student` | `student`   | `library`     |
| MongoDB    | `student` | `student`   | `library`     |

## Project structure

```
library-network/
├── docker-compose.yml
├── postgres/
│   ├── initdb/
│   │   ├── 10_library_schema.sql      # Tables, types, constraints
│   │   ├── 11_library_seed.sql        # Reference data
│   │   ├── 12_library_logic.sql       # Functions, trigger, procedure, views
│   │   └── 13_library_security.sql    # Roles, GRANT/REVOKE, RLS
│   └── performance/
│       └── 14_performance_schema.sql  # Component C: EXPLAIN (ANALYZE, BUFFERS) + indexing
└── mongo/
    ├── catalog_seed.js                # Document model + seed data
    ├── catalog_queries.js             # 5+ queries incl. aggregation
    └── performance/
        └── catalog_performance.js     # Component C: MongoDB explain + indexing
```

## Domain

A network of library branches sharing a common catalog. Members borrow physical copies of books, with fines for late returns. The catalog is modeled as rich documents in MongoDB (nested authors, editions, reviews), while all transactional operations (loans, fines, member management) live in PostgreSQL.
