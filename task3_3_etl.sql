TRUNCATE TABLE etl_error_log;
TRUNCATE TABLE fact_movie;
TRUNCATE TABLE dim_movie_profile;
TRUNCATE TABLE dim_genre;
TRUNCATE TABLE dim_country;

DROP TABLE IF EXISTS stg_dedup;
CREATE TABLE stg_dedup WITH (ORIENTATION = ROW) AS
SELECT * FROM (
    SELECT imdb_id, search_year, title, release_year, certificate, is_adult,
           production_status, runtime_seconds, release_date, release_date_precision,
           release_date_country, imdb_rating, imdb_votes, metascore,
           user_reviews_count, critic_reviews_count,
           budget_amount, budget_currency,
           gross_us_canada_amount, gross_worldwide_amount, gross_worldwide_currency,
           opening_weekend_us_canada_amount, award_wins, award_nominations,
           genres, countries_of_origin, languages, genre_count, country_count,
           ROW_NUMBER() OVER (PARTITION BY imdb_id
                              ORDER BY (release_year = search_year) DESC, search_year) AS rn
    FROM stg_movies_raw
    WHERE imdb_id IS NOT NULL AND length(imdb_id) > 0
) t
WHERE rn = 1;

INSERT INTO etl_error_log (imdb_id, search_year, rule_code, action_taken, detail)
SELECT imdb_id, search_year::int, 'R1_DUPLICATE_ID', 'REJECTED',
       'Same imdb_id found in more than one year file; extra copy not loaded'
FROM (
    SELECT imdb_id, search_year,
           ROW_NUMBER() OVER (PARTITION BY imdb_id
                              ORDER BY (release_year = search_year) DESC, search_year) AS rn
    FROM stg_movies_raw
    WHERE imdb_id IS NOT NULL AND length(imdb_id) > 0
) t
WHERE rn > 1;

INSERT INTO etl_error_log (imdb_id, search_year, rule_code, action_taken, detail)
SELECT COALESCE(imdb_id, '(null)'), search_year::int, 'R2_MISSING_ID', 'REJECTED',
       'imdb_id is empty; row cannot be identified'
FROM stg_movies_raw
WHERE imdb_id IS NULL OR length(imdb_id) = 0;

INSERT INTO etl_error_log (imdb_id, search_year, rule_code, action_taken, detail)
SELECT imdb_id, search_year::int, 'R3_PARTIAL_DATE', 'FIXED',
       'release_date "' || COALESCE(release_date, '') || '" (precision: '
       || COALESCE(release_date_precision, 'none') || ') is not a full day; mapped to Unknown date (-1)'
FROM stg_dedup
WHERE release_date !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' OR release_date IS NULL
      OR release_date_precision IS DISTINCT FROM 'day';

INSERT INTO etl_error_log (imdb_id, search_year, rule_code, action_taken, detail)
SELECT d.imdb_id, d.search_year::int, 'R4_DATE_OUT_OF_RANGE', 'FIXED',
       'release_date ' || d.release_date || ' is outside dim_date range; mapped to Unknown date (-1)'
FROM stg_dedup d
WHERE d.release_date ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' AND d.release_date_precision = 'day'
  AND NOT EXISTS (SELECT 1 FROM dim_date dd
                  WHERE dd.full_date = (CASE WHEN d.release_date ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                                             THEN d.release_date::date END));

INSERT INTO etl_error_log (imdb_id, search_year, rule_code, action_taken, detail)
SELECT imdb_id, search_year::int, 'R5_BAD_RATING', 'FIXED',
       'imdb_rating ' || imdb_rating || ' is outside 1-10; set to NULL'
FROM stg_dedup WHERE NULLIF(imdb_rating, '') IS NOT NULL
  AND (imdb_rating::numeric < 1 OR imdb_rating::numeric > 10);

INSERT INTO etl_error_log (imdb_id, search_year, rule_code, action_taken, detail)
SELECT imdb_id, search_year::int, 'R5_BAD_METASCORE', 'FIXED',
       'metascore ' || metascore || ' is outside 0-100; set to NULL'
FROM stg_dedup WHERE NULLIF(metascore, '') IS NOT NULL
  AND (metascore::numeric < 0 OR metascore::numeric > 100);

INSERT INTO etl_error_log (imdb_id, search_year, rule_code, action_taken, detail)
SELECT imdb_id, search_year::int, 'R5_NEGATIVE_MONEY', 'FIXED',
       'negative budget/gross/opening amount; set to NULL'
FROM stg_dedup
WHERE COALESCE(NULLIF(budget_amount, '')::numeric, 0) < 0
   OR COALESCE(NULLIF(gross_worldwide_amount, '')::numeric, 0) < 0
   OR COALESCE(NULLIF(gross_us_canada_amount, '')::numeric, 0) < 0
   OR COALESCE(NULLIF(opening_weekend_us_canada_amount, '')::numeric, 0) < 0;

DROP TABLE IF EXISTS stg_clean;
CREATE TABLE stg_clean WITH (ORIENTATION = ROW) AS
SELECT d.imdb_id,
       d.title,
       COALESCE(dd.date_key, -1)                                   AS date_key,
       NULLIF(d.release_date_country, '')                          AS release_country,
       COALESCE(NULLIF(d.certificate, ''), 'Unknown')              AS certificate,
       (d.is_adult = 'True')                                       AS is_adult,
       COALESCE(NULLIF(d.production_status, ''), 'Unknown')        AS production_status,
       round(NULLIF(d.runtime_seconds, '')::numeric / 60, 1)       AS runtime_minutes,
       CASE WHEN NULLIF(d.runtime_seconds, '') IS NULL THEN 'Unknown'
            WHEN d.runtime_seconds::numeric / 60 < 60   THEN 'Short'
            WHEN d.runtime_seconds::numeric / 60 <= 120 THEN 'Standard'
            ELSE 'Long' END                                        AS runtime_category,
       COALESCE((floor(NULLIF(d.release_year, '')::numeric / 10) * 10)::int, 0) AS release_decade,
       CASE WHEN NULLIF(d.imdb_rating, '')::numeric BETWEEN 1 AND 10
            THEN NULLIF(d.imdb_rating, '')::numeric END            AS imdb_rating,
       CASE WHEN NULLIF(d.metascore, '')::numeric BETWEEN 0 AND 100
            THEN NULLIF(d.metascore, '')::numeric END              AS metascore,
       NULLIF(d.imdb_votes, '')::int                               AS imdb_votes,
       NULLIF(d.user_reviews_count, '')::int                       AS user_reviews_count,
       NULLIF(d.critic_reviews_count, '')::int                     AS critic_reviews_count,
       NULLIF(d.award_wins, '')::int                               AS award_wins,
       NULLIF(d.award_nominations, '')::int                        AS award_nominations,
       CASE WHEN NULLIF(d.budget_amount, '')::numeric >= 0
            THEN NULLIF(d.budget_amount, '')::numeric END          AS budget_amount,
       NULLIF(d.budget_currency, '')                               AS budget_currency,
       CASE WHEN NULLIF(d.gross_worldwide_amount, '')::numeric >= 0
            THEN NULLIF(d.gross_worldwide_amount, '')::numeric END AS gross_worldwide_amount,
       NULLIF(d.gross_worldwide_currency, '')                      AS gross_worldwide_currency,
       CASE WHEN NULLIF(d.gross_us_canada_amount, '')::numeric >= 0
            THEN NULLIF(d.gross_us_canada_amount, '')::numeric END AS gross_us_canada_amount,
       CASE WHEN NULLIF(d.opening_weekend_us_canada_amount, '')::numeric >= 0
            THEN NULLIF(d.opening_weekend_us_canada_amount, '')::numeric END AS opening_weekend_amount,
       COALESCE(substring(d.genres from '^\["([^"]*)"'), 'Unknown')            AS primary_genre,
       COALESCE(substring(d.genres from '^\["[^"]*", "([^"]*)"'), 'None')      AS secondary_genre,
       COALESCE(NULLIF(d.genre_count, '')::int, 0)                             AS genre_count,
       COALESCE(substring(d.countries_of_origin from '^\["([^"]*)"'), 'Unknown') AS origin_country,
       COALESCE(substring(d.languages from '^\["([^"]*)"'), 'Unknown')         AS primary_language,
       (COALESCE(NULLIF(d.country_count, '')::int, 0) > 1)                     AS is_co_production
FROM stg_dedup d
LEFT JOIN dim_date dd
       ON dd.full_date = (CASE WHEN d.release_date_precision = 'day'
                                AND d.release_date ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                               THEN d.release_date::date END);

INSERT INTO dim_movie_profile
SELECT row_number() OVER (ORDER BY certificate, is_adult, production_status, runtime_category, release_decade),
       certificate, is_adult, production_status, runtime_category, release_decade
FROM (SELECT DISTINCT certificate, is_adult, production_status, runtime_category, release_decade
      FROM stg_clean) x;

INSERT INTO dim_genre
SELECT row_number() OVER (ORDER BY primary_genre, secondary_genre, genre_count),
       primary_genre, secondary_genre, genre_count
FROM (SELECT DISTINCT primary_genre, secondary_genre, genre_count FROM stg_clean) x;

INSERT INTO dim_country
SELECT row_number() OVER (ORDER BY origin_country, primary_language, is_co_production),
       origin_country, primary_language, is_co_production
FROM (SELECT DISTINCT origin_country, primary_language, is_co_production FROM stg_clean) x;

INSERT INTO fact_movie
    (date_key, profile_key, genre_key, country_key, imdb_id, title, release_country,
     movie_count, runtime_minutes, imdb_rating, metascore, imdb_votes,
     user_reviews_count, critic_reviews_count, award_wins, award_nominations,
     budget_amount, budget_currency, gross_worldwide_amount, gross_worldwide_currency,
     gross_us_canada_amount, opening_weekend_amount, gross_minus_budget)
SELECT c.date_key, p.profile_key, g.genre_key, k.country_key, c.imdb_id, c.title, c.release_country,
       1, c.runtime_minutes, c.imdb_rating, c.metascore, c.imdb_votes,
       c.user_reviews_count, c.critic_reviews_count, c.award_wins, c.award_nominations,
       c.budget_amount, c.budget_currency, c.gross_worldwide_amount, c.gross_worldwide_currency,
       c.gross_us_canada_amount, c.opening_weekend_amount,
       CASE WHEN c.budget_amount IS NOT NULL AND c.gross_worldwide_amount IS NOT NULL
                 AND c.budget_currency = c.gross_worldwide_currency
            THEN c.gross_worldwide_amount - c.budget_amount END
FROM stg_clean c
JOIN dim_movie_profile p ON p.certificate = c.certificate AND p.is_adult = c.is_adult
                        AND p.production_status = c.production_status
                        AND p.runtime_category = c.runtime_category
                        AND p.release_decade = c.release_decade
JOIN dim_genre   g ON g.primary_genre = c.primary_genre AND g.secondary_genre = c.secondary_genre
                  AND g.genre_count = c.genre_count
JOIN dim_country k ON k.origin_country = c.origin_country AND k.primary_language = c.primary_language
                  AND k.is_co_production = c.is_co_production;

SELECT (SELECT COUNT(*) FROM stg_movies_raw)  AS staging_rows,
       (SELECT COUNT(*) FROM fact_movie)       AS fact_rows,
       (SELECT COUNT(*) FROM etl_error_log WHERE action_taken = 'REJECTED') AS rejected,
       (SELECT COUNT(*) FROM etl_error_log WHERE action_taken = 'FIXED')    AS fixed_issues;