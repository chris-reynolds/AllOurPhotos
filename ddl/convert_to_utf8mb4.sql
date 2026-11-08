-- Convert all AllOurPhotos tables from latin1 to utf8mb4.
--
-- Why: the tables came over from the Pi's MariaDB as latin1_swedish_ci.  On the
-- Docker MySQL 8 server the connection is utf8mb4_0900_ai_ci, so a text search
-- containing any character outside latin1 (macrons such as "a-macron", emoji,
-- etc.) fails with:
--   1267 Illegal mix of collations (latin1_swedish_ci,IMPLICIT) and
--        (utf8mb4_0900_ai_ci,COERCIBLE) for operation 'like'
--
-- BACK UP FIRST (e.g. docker exec <mysql-container> mysqldump allourphotos).
--
-- Notes
--  * aopsnaps.metadata is varchar(32000).  As utf8mb4 that is 128000 bytes,
--    over the 65535 row limit, and strict mode rejects it.  Longest value in use
--    is ~9000 chars, so it becomes MEDIUMTEXT.
--  * Existing text is converted as-is.  ~250 'location' rows are already
--    UTF-8 bytes stored in latin1 (they show as "mÃ©tropolitaine" today);
--    they will look the same afterwards.  Repairing them is a separate step.
--  * Run this against the MySQL 8 server only (the Pi MariaDB is unaffected).

USE allourphotos;

ALTER TABLE aopsnaps MODIFY metadata MEDIUMTEXT CHARACTER SET latin1 NULL;

ALTER TABLE aopsnaps      CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
ALTER TABLE aopalbums     CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
ALTER TABLE aopalbum_items CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
ALTER TABLE aopsessions   CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
ALTER TABLE aopusers      CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

ALTER DATABASE allourphotos CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

-- Verify: should list only utf8mb4 / utf8mb4_0900_ai_ci
SELECT table_name, column_name, character_set_name, collation_name
  FROM information_schema.columns
 WHERE table_schema = 'allourphotos' AND character_set_name IS NOT NULL
   AND collation_name <> 'utf8mb4_0900_ai_ci';
