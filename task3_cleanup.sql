-- Removes the 2 simulated test rows from staging (run before the FINAL ETL load)
DELETE FROM stg_movies_raw
WHERE imdb_id = 'tt9990001'
   OR (imdb_id = 'tt4154796' AND search_year = '2020');
