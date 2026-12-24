-- =====================================================================
-- CIT6234 Assignment 1 - Task 3 (Member 1) | Step 1: EXTRACT
-- Creates the staging table (raw copy of the CSV files, all TEXT) and the
-- ETL error log, then loads the 37 year files 1990-2026.
-- CSV files must be inside the container at /tmp/imdb/
-- =====================================================================

DROP TABLE IF EXISTS stg_movies_raw;
CREATE TABLE stg_movies_raw (
    imdb_id TEXT,
    search_year TEXT,
    listing_rank TEXT,
    listing_title TEXT,
    title TEXT,
    original_title TEXT,
    title_type TEXT,
    release_year TEXT,
    is_adult TEXT,
    production_status TEXT,
    plot TEXT,
    poster_url TEXT,
    certificate TEXT,
    runtime_seconds TEXT,
    release_date TEXT,
    release_date_precision TEXT,
    release_date_country TEXT,
    imdb_rating TEXT,
    imdb_votes TEXT,
    metascore TEXT,
    top_rated_rank TEXT,
    rating_histogram TEXT,
    user_reviews_count TEXT,
    critic_reviews_count TEXT,
    budget_amount TEXT,
    budget_currency TEXT,
    gross_us_canada_amount TEXT,
    gross_us_canada_currency TEXT,
    gross_worldwide_amount TEXT,
    gross_worldwide_currency TEXT,
    opening_weekend_us_canada_amount TEXT,
    opening_weekend_us_canada_currency TEXT,
    opening_weekend_end_date TEXT,
    award_wins TEXT,
    award_nominations TEXT,
    prestigious_award_name TEXT,
    prestigious_award_wins TEXT,
    prestigious_award_nominations TEXT,
    genres TEXT,
    interests TEXT,
    keywords TEXT,
    keywords_total TEXT,
    countries_of_origin TEXT,
    languages TEXT,
    production_companies TEXT,
    filming_locations TEXT,
    filming_locations_total TEXT,
    similar_movie_ids TEXT,
    similar_movie_titles TEXT,
    similar_movies_status TEXT,
    sex_nudity_severity TEXT,
    violence_gore_severity TEXT,
    profanity_severity TEXT,
    alcohol_drugs_smoking_severity TEXT,
    frightening_intense_scenes_severity TEXT,
    certificates_by_country TEXT,
    certificates_total TEXT,
    directors TEXT,
    directors_ids TEXT,
    writers TEXT,
    writers_ids TEXT,
    cast_names TEXT,   -- renamed: "cast" is a reserved word in SQL
    cast_ids TEXT,
    producers TEXT,
    producers_ids TEXT,
    composers TEXT,
    composers_ids TEXT,
    cinematographers TEXT,
    cinematographers_ids TEXT,
    editors TEXT,
    editors_ids TEXT,
    casting_directors TEXT,
    casting_directors_ids TEXT,
    production_designers TEXT,
    production_designers_ids TEXT,
    costume_designers TEXT,
    costume_designers_ids TEXT,
    cast_characters TEXT,
    cast_total TEXT,
    credits_incomplete TEXT,
    release_dates TEXT,
    release_dates_total TEXT,
    akas TEXT,
    akas_total TEXT,
    release_info_complete TEXT,
    scraped_at TEXT,
    runtime_minutes TEXT,
    first_release_date TEXT,
    release_decade TEXT,
    release_month TEXT,
    release_weekday TEXT,
    gross_minus_budget TEXT,
    gross_to_budget_ratio TEXT,
    gross_comparison_currency TEXT,
    genre_count TEXT,
    country_count TEXT,
    language_count TEXT,
    cast_count TEXT
) WITH (ORIENTATION = ROW);

-- Error / audit log: every rejected or fixed record is written here by the ETL
DROP TABLE IF EXISTS etl_error_log;
CREATE TABLE etl_error_log (
    log_time     TIMESTAMP DEFAULT now(),
    imdb_id      VARCHAR(20),
    search_year  INT,
    rule_code    VARCHAR(30),     -- which data quality rule fired
    action_taken VARCHAR(10),     -- REJECTED (not loaded) or FIXED (loaded after correction)
    detail       VARCHAR(200)
) WITH (ORIENTATION = ROW);

-- Load one file per release year (client-side copy, runs inside the container)
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1990.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1991.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1992.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1993.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1994.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1995.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1996.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1997.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1998.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_1999.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2000.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2001.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2002.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2003.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2004.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2005.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2006.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2007.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2008.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2009.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2010.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2011.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2012.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2013.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2014.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2015.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2016.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2017.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2018.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2019.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2020.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2021.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2022.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2023.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2024.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2025.csv' WITH CSV HEADER
\copy stg_movies_raw FROM '/tmp/imdb/merged_movies_data_2026.csv' WITH CSV HEADER

-- Check: expect 37000 rows (37 files x 1000 films)
SELECT COUNT(*) AS staging_rows, MIN(search_year) AS first_year, MAX(search_year) AS last_year
FROM stg_movies_raw;
