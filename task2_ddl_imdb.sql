-- =====================================================================
-- CIT6234 Assignment 1 - Task 2 (Member 1)  |  DRAFT v1 (confirm with Member 3)
-- Dataset : IMDb Movies by Year (1920-2026), Kaggle (raedaddala)
-- Grain   : One row in fact_movie = one movie (one IMDb title)
-- Scope   : movies with release year 1990-2026 (change range below if the group decides otherwise)
-- Holidays: US federal holidays (IMDb listing is sorted by US box office)
-- =====================================================================

-- CREATE DATABASE imdb_dw;
-- \c imdb_dw

DROP TABLE IF EXISTS fact_movie;
DROP TABLE IF EXISTS dim_date;
DROP TABLE IF EXISTS dim_movie_profile;
DROP TABLE IF EXISTS dim_genre;
DROP TABLE IF EXISTS dim_country;

-- ---------------------------------------------------------------------
-- DIMENSIONS (column-store, surrogate keys)
-- ---------------------------------------------------------------------
CREATE TABLE dim_date (
    date_key         INT         NOT NULL,   -- yyyymmdd; -1 = Unknown date
    full_date        DATE        NOT NULL,
    day_of_week_num  SMALLINT,               -- 0 = Sunday
    day_name         VARCHAR(10),
    day_of_month     SMALLINT,
    month_num        SMALLINT,
    month_name       VARCHAR(10),
    quarter_num      SMALLINT,
    year_num         SMALLINT,
    decade           SMALLINT,
    is_weekend       BOOLEAN,
    is_holiday       BOOLEAN,
    holiday_name     VARCHAR(40)
) WITH (ORIENTATION = COLUMN);

CREATE TABLE dim_movie_profile (
    profile_key       INT          NOT NULL,   -- surrogate key
    certificate       VARCHAR(20),             -- certificate (e.g. PG-13, R)
    is_adult          BOOLEAN,
    production_status VARCHAR(20),             -- e.g. released
    runtime_category  VARCHAR(10),             -- Short (<60), Standard (60-120), Long (>120), Unknown
    release_decade    SMALLINT
) WITH (ORIENTATION = COLUMN);

CREATE TABLE dim_genre (
    genre_key        INT          NOT NULL,    -- surrogate key
    primary_genre    VARCHAR(40),              -- first genre in the genres array
    secondary_genre  VARCHAR(40),              -- second genre ('None' if only one genre)
    genre_count      SMALLINT                  -- number of genres on the title
) WITH (ORIENTATION = COLUMN);

CREATE TABLE dim_country (
    country_key       INT          NOT NULL,   -- surrogate key
    origin_country    VARCHAR(60),             -- first country of origin
    primary_language  VARCHAR(40),             -- first language
    is_co_production  BOOLEAN                  -- country_count > 1
) WITH (ORIENTATION = COLUMN);

-- ---------------------------------------------------------------------
-- FACT TABLE
-- ---------------------------------------------------------------------
CREATE TABLE fact_movie (
    date_key            INT           NOT NULL,   -- FK dim_date (release date, -1 if unknown)
    profile_key         INT           NOT NULL,   -- FK dim_movie_profile
    genre_key           INT           NOT NULL,   -- FK dim_genre
    country_key         INT           NOT NULL,   -- FK dim_country
    imdb_id             VARCHAR(12)   NOT NULL,   -- degenerate dimension
    title               VARCHAR(300),             -- degenerate dimension
    release_country     VARCHAR(60),              -- country of the release date (US holidays fit US releases best)
    movie_count         SMALLINT      NOT NULL,   -- always 1
    runtime_minutes     NUMERIC(6,1),
    imdb_rating         NUMERIC(3,1),             -- NULL when unrated
    metascore           SMALLINT,
    imdb_votes          INT,
    user_reviews_count  INT,
    critic_reviews_count INT,
    award_wins          INT,
    award_nominations   INT,
    budget_amount       BIGINT,                   -- in budget_currency (no conversion)
    budget_currency     CHAR(3),
    gross_worldwide_amount BIGINT,
    gross_worldwide_currency CHAR(3),
    gross_us_canada_amount BIGINT,
    opening_weekend_amount BIGINT,                -- US/Canada opening weekend
    gross_minus_budget  BIGINT                    -- only when same currency, else NULL
) WITH (ORIENTATION = COLUMN);

-- ---------------------------------------------------------------------
-- DIM_DATE: 1990-01-01 to 2026-12-31, US federal holidays (rule based)
-- ---------------------------------------------------------------------
INSERT INTO dim_date VALUES
 (-1, DATE '1900-01-01', NULL, 'Unknown', NULL, NULL, 'Unknown', NULL, NULL, NULL, FALSE, FALSE, NULL);

INSERT INTO dim_date
SELECT to_char(d, 'YYYYMMDD')::int,
       d,
       extract(dow FROM d)::smallint,
       trim(to_char(d, 'Day')),
       extract(day FROM d)::smallint,
       extract(month FROM d)::smallint,
       trim(to_char(d, 'Month')),
       extract(quarter FROM d)::smallint,
       extract(year FROM d)::smallint,
       (floor(extract(year FROM d) / 10) * 10)::smallint,
       (extract(dow FROM d) IN (0, 6)),
       (hn IS NOT NULL),
       hn
FROM (
    SELECT d::date AS d,
           CASE
             WHEN extract(month FROM d) = 1  AND extract(day FROM d) = 1  THEN 'New Year''s Day'
             WHEN extract(month FROM d) = 1  AND extract(dow FROM d) = 1
                  AND extract(day FROM d) BETWEEN 15 AND 21              THEN 'Martin Luther King Jr. Day'
             WHEN extract(month FROM d) = 2  AND extract(dow FROM d) = 1
                  AND extract(day FROM d) BETWEEN 15 AND 21              THEN 'Presidents'' Day'
             WHEN extract(month FROM d) = 5  AND extract(dow FROM d) = 1
                  AND extract(day FROM d) >= 25                          THEN 'Memorial Day'
             WHEN extract(month FROM d) = 6  AND extract(day FROM d) = 19
                  AND extract(year FROM d) >= 2021                       THEN 'Juneteenth'
             WHEN extract(month FROM d) = 7  AND extract(day FROM d) = 4  THEN 'Independence Day'
             WHEN extract(month FROM d) = 9  AND extract(dow FROM d) = 1
                  AND extract(day FROM d) BETWEEN 1 AND 7                THEN 'Labor Day'
             WHEN extract(month FROM d) = 10 AND extract(dow FROM d) = 1
                  AND extract(day FROM d) BETWEEN 8 AND 14               THEN 'Columbus Day'
             WHEN extract(month FROM d) = 11 AND extract(day FROM d) = 11 THEN 'Veterans Day'
             WHEN extract(month FROM d) = 11 AND extract(dow FROM d) = 4
                  AND extract(day FROM d) BETWEEN 22 AND 28              THEN 'Thanksgiving Day'
             WHEN extract(month FROM d) = 12 AND extract(day FROM d) = 25 THEN 'Christmas Day'
           END AS hn
    FROM generate_series('1990-01-01'::timestamp, '2026-12-31'::timestamp, '1 day') AS g(d)
) x;

-- Task 2.3 required output
SELECT * FROM dim_date WHERE is_holiday = TRUE ORDER BY full_date;

-- Holiday distribution by quarter (all years combined)
SELECT quarter_num, COUNT(*) AS holidays
FROM dim_date WHERE is_holiday = TRUE
GROUP BY quarter_num ORDER BY quarter_num;
