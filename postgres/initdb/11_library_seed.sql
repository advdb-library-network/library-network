-- ============================================================================
-- Library Network — Reference / Seed Data
-- Hand-written rows for testing and demo. Bulk data for Component C comes later.
-- ============================================================================

-- ===== Branches (5 branches) =====
INSERT INTO lib.branches (branch_id, name, addr, phone) VALUES
(1, 'Bibliothèque Centrale',      ROW('Rue Didouche Mourad','Constantine','25000')::lib.address_t, '031-61-00-00'),
(2, 'Bibliothèque Universitaire',  ROW('Campus Nouvelle Ville','Constantine','25100')::lib.address_t, '031-81-11-11'),
(3, 'Médiathèque Alger',          ROW('Rue Larbi Ben Mhidi','Algiers','16000')::lib.address_t, '021-73-22-22'),
(4, 'Bibliothèque Oran',          ROW('Boulevard Emir AEK','Oran','31000')::lib.address_t, '041-33-44-55'),
(5, 'Bibliothèque Annaba',        ROW('Avenue de lALN','Annaba','23000')::lib.address_t, '038-86-77-88');

-- ===== Categories (8 categories) =====
INSERT INTO lib.categories (category_id, name, description) VALUES
(1,  'Informatique',   'Programmation, bases de données, réseaux'),
(2,  'Mathématiques',  'Algèbre, analyse, probabilités'),
(3,  'Physique',       'Mécanique, électromagnétisme, optique'),
(4,  'Littérature',    'Romans, poésie, théâtre'),
(5,  'Histoire',       'Histoire ancienne et moderne'),
(6,  'Médecine',       'Sciences médicales et pharmaceutiques'),
(7,  'Droit',          'Droit civil, pénal, commercial'),
(8,  'Économie',       'Microéconomie, macroéconomie, finance');

-- ===== Algerian Authors (10 authors) =====
INSERT INTO lib.authors
    (author_id, first_name, last_name, birth_year, nationality)
VALUES
(1,  'Mouloud',   'Feraoun',   1913, 'Algerian'),
(2,  'Kateb',    'Yacine',    1929, 'Algerian'),
(3,  'Mohammed', 'Dib',       1920, 'Algerian'),
(4,  'Assia',    'Djebar',    1936, 'Algerian'),
(5,  'Mouloud',  'Mammeri',   1917, 'Algerian'),
(6,  'Malek',    'Haddad',    1927, 'Algerian'),
(7,  'Rachid',   'Boudjedra', 1941, 'Algerian'),
(8,  'Tahar',    'Djaout',    1954, 'Algerian'),
(9,  'Rachid',   'Mimouni',   1945, 'Algerian'),
(10, 'Boualem',  'Sansal',    1949, 'Algerian');

-- ===== Algerian Literature (15 books) =====
INSERT INTO lib.titles
    (title_id, name, isbn, category_id, publication_year, publisher, tags, language)
VALUES
(1, 'Le Fils du pauvre',
    NULL, 4, 1950, 'Cahiers du Nouvel Humanisme',
    ARRAY['Algerian literature','novel','Kabylie','autobiography'], 'fr'),

(2, 'La Terre et le Sang',
    NULL, 4, 1953, 'Le Seuil',
    ARRAY['Algerian literature','novel','Kabylie','identity'], 'fr'),

(3, 'Nedjma',
    NULL, 4, 1956, 'Le Seuil',
    ARRAY['Algerian literature','novel','identity','colonialism'], 'fr'),

(4, 'Le Polygone étoilé',
    NULL, 4, 1966, 'Le Seuil',
    ARRAY['Algerian literature','novel','memory','identity'], 'fr'),

(5, 'La Grande Maison',
    NULL, 4, 1952, 'Le Seuil',
    ARRAY['Algerian literature','novel','colonialism','society'], 'fr'),

(6, 'L''Incendie',
    NULL, 4, 1954, 'Le Seuil',
    ARRAY['Algerian literature','novel','rural life','colonialism'], 'fr'),

(7, 'La Soif',
    NULL, 4, 1957, 'Julliard',
    ARRAY['Algerian literature','novel','women','society'], 'fr'),

(8, 'Les Enfants du nouveau monde',
    NULL, 4, 1962, 'Julliard',
    ARRAY['Algerian literature','novel','Algerian revolution','women'], 'fr'),

(9, 'La Colline oubliée',
    NULL, 4, 1952, 'Plon',
    ARRAY['Algerian literature','novel','Kabylie','tradition'], 'fr'),

(10, 'L''Opium et le bâton',
    NULL, 4, 1965, 'Plon',
    ARRAY['Algerian literature','novel','Algerian war','resistance'], 'fr'),

(11, 'La Dernière Impression',
    NULL, 4, 1958, 'Julliard',
    ARRAY['Algerian literature','novel','war','identity'], 'fr'),

(12, 'La Répudiation',
    NULL, 4, 1969, 'Denoël',
    ARRAY['Algerian literature','novel','society','family'], 'fr'),

(13, 'Les Chercheurs d''os',
    NULL, 4, 1984, 'Le Seuil',
    ARRAY['Algerian literature','novel','memory','history'], 'fr'),

(14, 'Le Fleuve détourné',
    '978-2-221-00960-4', 4, 1982, 'Robert Laffont',
    ARRAY['Algerian literature','novel','politics','society'], 'fr'),

(15, 'Le Serment des barbares',
    '978-2-07-041806-0', 4, 1999, 'Gallimard',
    ARRAY['Algerian literature','novel','Algeria','politics'], 'fr');

-- ===== Link Algerian Books to Their Authors =====
INSERT INTO lib.title_authors (title_id, author_id) VALUES
(1, 1),    -- Mouloud Feraoun: Le Fils du pauvre
(2, 1),    -- Mouloud Feraoun: La Terre et le Sang
(3, 2),    -- Kateb Yacine: Nedjma
(4, 2),    -- Kateb Yacine: Le Polygone étoilé
(5, 3),    -- Mohammed Dib: La Grande Maison
(6, 3),    -- Mohammed Dib: L'Incendie
(7, 4),    -- Assia Djebar: La Soif
(8, 4),    -- Assia Djebar: Les Enfants du nouveau monde
(9, 5),    -- Mouloud Mammeri: La Colline oubliée
(10, 5),   -- Mouloud Mammeri: L'Opium et le bâton
(11, 6),   -- Malek Haddad: La Dernière Impression
(12, 7),   -- Rachid Boudjedra: La Répudiation
(13, 8),   -- Tahar Djaout: Les Chercheurs d'os
(14, 9),   -- Rachid Mimouni: Le Fleuve détourné
(15, 10);  -- Boualem Sansal: Le Serment des barbares

-- ===== Student members (5 students) =====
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

-- ===== Staff members (3 staff) =====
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

-- ===== Physical copies (30 copies) =====
INSERT INTO lib.copies (copy_id, title_id, branch_id, status, acquisition_date) VALUES
(1,  1, 1, 'available', '2020-09-01'),
(2,  1, 1, 'available', '2020-09-01'),
(3,  1, 2, 'available', '2021-01-15'),
(4,  1, 3, 'borrowed',  '2021-01-15'),
(5,  2, 1, 'available', '2022-03-10'),
(6,  2, 2, 'available', '2022-03-10'),
(7,  2, 4, 'available', '2022-03-10'),
(8,  3, 1, 'available', '2019-06-01'),
(9,  3, 2, 'borrowed',  '2019-06-01'),
(10, 4, 1, 'available', '2018-02-20'),
(11, 5, 2, 'available', '2021-09-01'),
(12, 5, 3, 'available', '2021-09-01'),
(13, 6, 1, 'available', '2020-11-10'),
(14, 7, 1, 'borrowed',  '2022-01-15'),
(15, 7, 2, 'available', '2022-01-15'),
(16, 8, 1, 'available', '2020-05-20'),
(17, 9, 3, 'available', '2019-08-01'),
(18, 10, 1, 'available', '2015-03-10'),
(19, 10, 3, 'available', '2015-03-10'),
(20, 10, 4, 'available', '2015-03-10'),
(21, 11, 1, 'borrowed',  '2016-05-15'),
(22, 11, 2, 'available', '2016-05-15'),
(23, 12, 1, 'available', '2017-01-20'),
(24, 13, 3, 'available', '2021-04-01'),
(25, 14, 4, 'available', '2020-10-10'),
(26, 14, 1, 'available', '2020-10-10'),
(27, 15, 3, 'available', '2019-07-01'),
(28, 15, 5, 'available', '2019-07-01'),
(29, 6,  5, 'available', '2023-01-01'),
(30, 3,  4, 'available', '2023-01-01');

-- ===== Reference loans (10 loans) =====
INSERT INTO lib.loans (copy_id, member_id, branch_id, borrowed_on, due_date, returned_on) VALUES
(1,  1, 1, '2026-09-01', '2026-09-15', '2026-09-14'),
(2,  2, 1, '2026-09-05', '2026-09-19', '2026-09-18'),
(5,  3, 1, '2026-10-01', '2026-10-15', '2026-10-20'),
(8,  1, 1, '2026-10-10', '2026-10-24', '2026-10-23'),
(4,  4, 3, '2026-10-15', '2026-10-29', NULL),
(9,  3, 2, '2026-11-01', '2026-11-15', NULL),
(11, 2, 2, '2026-11-10', '2026-11-24', '2026-11-22'),
(18, 5, 1, '2026-11-15', '2026-11-29', '2026-11-28'),
(14, 1, 1, '2026-11-20', '2026-12-04', NULL),
(21, 3, 1, '2026-11-25', '2026-12-09', NULL);

-- ===== Reference fines (2 fines) =====
INSERT INTO lib.fines (loan_id, amount, reason, paid) VALUES
(3, 250.00, 'Retard de 5 jours (50 DA/jour)', TRUE),
(5, 1650.00, 'Retard de 33 jours — livre non rendu', FALSE);

-- ===== Seed loading confirmation =====
SELECT 'Library seed data loaded: '
       || (SELECT count(*) FROM lib.titles) || ' titles, '
       || (SELECT count(*) FROM ONLY lib.members) || ' direct members + '
       || (SELECT count(*) FROM lib.student_members) || ' students + '
       || (SELECT count(*) FROM lib.staff_members) || ' staff, '
       || (SELECT count(*) FROM lib.copies) || ' copies, '
       || (SELECT count(*) FROM lib.loans) || ' loans'
       AS status;
