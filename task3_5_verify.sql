-- =====================================================================
-- CIT6234 Assignment 1 - Task 3.3 | Step 5: VERIFICATION + Task 2.3 comparison
-- Before this step: remove the 2 test rows and run task3_3_etl.sql again
-- (see the commands in the chat) so the final load contains only real data.
-- =====================================================================

-- 1. Row count reconciliation (raw = fact + rejected)
SELECT 'Source (raw)' AS source, COUNT(*) AS row_count FROM stg_movies_raw
UNION ALL
SELECT 'Rejected (error log)', COUNT(*) FROM etl_error_log WHERE action_taken = 'REJECTED'
UNION ALL
SELECT 'Fact Table', COUNT(*) FROM fact_movie;

-- 2. Orphan record check (every value should be 0)
SELECT 'dim_date' AS dimension, COUNT(*) AS orphans FROM fact_movie f
  LEFT JOIN dim_date d ON f.date_key = d.date_key WHERE d.date_key IS NULL
UNION ALL
SELECT 'dim_movie_profile', COUNT(*) FROM fact_movie f
  LEFT JOIN dim_movie_profile p ON f.profile_key = p.profile_key WHERE p.profile_key IS NULL
UNION ALL
SELECT 'dim_genre', COUNT(*) FROM fact_movie f
  LEFT JOIN dim_genre g ON f.genre_key = g.genre_key WHERE g.genre_key IS NULL
UNION ALL
SELECT 'dim_country', COUNT(*) FROM fact_movie f
  LEFT JOIN dim_country c ON f.country_key = c.country_key WHERE c.country_key IS NULL;

-- 3. Date range check (-1 is the Unknown date member)
SELECT MIN(date_key) AS min_key, MAX(date_key) AS max_key FROM fact_movie;
SELECT MIN(date_key) AS min_known_key, MAX(date_key) AS max_known_key
FROM fact_movie WHERE date_key <> -1;

-- Task 2.3: are movie releases more or less frequent on US holidays?
-- (US releases only, full release dates only)
SELECT t.day_type, t.calendar_days, COALESCE(m.movies, 0) AS movies_released,
       ROUND(COALESCE(m.movies, 0)::numeric / t.calendar_days, 3) AS movies_per_day,
       m.avg_opening_weekend
FROM (SELECT CASE WHEN is_holiday THEN 'Holiday'
                  WHEN is_weekend THEN 'Weekend'
                  ELSE 'Non-holiday weekday' END AS day_type,
             COUNT(*) AS calendar_days
      FROM dim_date WHERE date_key <> -1 GROUP BY 1) t
LEFT JOIN (SELECT CASE WHEN d.is_holiday THEN 'Holiday'
                       WHEN d.is_weekend THEN 'Weekend'
                       ELSE 'Non-holiday weekday' END AS day_type,
                  COUNT(*) AS movies,
                  ROUND(AVG(f.opening_weekend_amount), 0) AS avg_opening_weekend
           FROM fact_movie f JOIN dim_date d ON d.date_key = f.date_key
           WHERE f.date_key <> -1 AND f.release_country = 'United States'
           GROUP BY 1) m ON m.day_type = t.day_type
ORDER BY t.day_type;
