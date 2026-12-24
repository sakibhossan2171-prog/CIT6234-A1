-- =====================================================================
-- CIT6234 Assignment 1 - Task 3.2 | Step 4: PROOF that the issues were handled
-- Run AFTER task3_3_etl.sql.
-- =====================================================================

-- SCREENSHOT 2: the cleaned record in the fact table
-- (date_key = -1 -> Unknown date, rating and budget set to NULL)
SELECT imdb_id, title, date_key, imdb_rating, budget_amount
FROM fact_movie WHERE imdb_id = 'tt9990001';

-- Duplicate handled: only ONE copy of tt4154796 is loaded
SELECT imdb_id, title, COUNT(*) AS copies_in_fact
FROM fact_movie WHERE imdb_id = 'tt4154796' GROUP BY imdb_id, title;

-- Error logging mechanism: where rejected / fixed rows are recorded
SELECT imdb_id, rule_code, action_taken, detail
FROM etl_error_log
WHERE imdb_id IN ('tt9990001', 'tt4154796')
ORDER BY imdb_id, rule_code;

-- Summary of everything the ETL rejected or fixed
SELECT rule_code, action_taken, COUNT(*) AS records
FROM etl_error_log GROUP BY rule_code, action_taken ORDER BY rule_code;
