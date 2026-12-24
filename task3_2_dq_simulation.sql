-- =====================================================================
-- CIT6234 Assignment 1 - Task 3.2 | Step 2: SIMULATE data quality issues
-- Run AFTER task3_1_staging.sql and BEFORE task3_3_etl.sql.
-- Adds 2 test rows to the staging table (ids tt9990001 / tt9990002):
--   tt9990001 : rating 11.5 (impossible), budget -5000 (negative),
--               release_date '2019-03' (month only, not a full day)
--   tt9990002 : a second copy of tt4154796 (duplicate imdb_id in the 2020 file)
-- =====================================================================

INSERT INTO stg_movies_raw
 (imdb_id, search_year, title, release_year, certificate, is_adult, production_status,
  runtime_seconds, release_date, release_date_precision, release_date_country,
  imdb_rating, imdb_votes, metascore, budget_amount, budget_currency,
  genres, countries_of_origin, languages, genre_count, country_count)
VALUES
 ('tt9990001', '2019', 'TEST - Bad Data Movie', '2019', 'PG', 'False', 'released',
  '5400', '2019-03', 'month', 'United States',
  '11.5', '1200', '55', '-5000', 'USD',
  '["Drama", "Comedy"]', '["United States"]', '["English"]', '2', '1');

INSERT INTO stg_movies_raw (imdb_id, search_year, title, release_year, release_date,
                            release_date_precision, release_date_country, imdb_rating,
                            genres, countries_of_origin, languages, genre_count, country_count)
SELECT imdb_id, '2020', title, release_year, release_date,
       release_date_precision, release_date_country, imdb_rating,
       genres, countries_of_origin, languages, genre_count, country_count
FROM stg_movies_raw WHERE imdb_id = 'tt4154796' AND search_year = '2019';

-- SCREENSHOT 1: the raw problematic data (before ETL)
SELECT imdb_id, search_year, title, release_date, release_date_precision, imdb_rating, budget_amount
FROM stg_movies_raw WHERE imdb_id = 'tt9990001';

SELECT imdb_id, search_year, release_year, title
FROM stg_movies_raw WHERE imdb_id = 'tt4154796' ORDER BY search_year;
