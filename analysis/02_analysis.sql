-- Open parking.sqlite, then run the numbered sections individually.
-- The raw rows and the views are already in that database.

-- 1. Audit the sample. Read each number before drawing a conclusion.
SELECT
    (SELECT COUNT(*) FROM parking_readings) AS source_rows,
    (SELECT COUNT(DISTINCT park_id) FROM parking_readings) AS source_series,
    (SELECT COUNT(*) FROM coded_readings) AS scoped_rows,
    (SELECT COUNT(*) FROM distinct_readings) AS after_exact_duplicates,
    (SELECT COUNT(*) FROM unique_snapshots) AS after_timestamp_conflicts,
    (SELECT COUNT(*) FROM clean_readings) AS clean_readings,
    (SELECT COUNT(*) FROM reading_pairs) AS comparable_pairs;

-- 2. How often do available spaces become scarce at the next reading?
-- Only include observations with more than 5 free spaces now.
-- A near-full event means at most 5 free spaces at the next reading.
SELECT period,
       COUNT(*) AS eligible_readings,
       COUNT(DISTINCT park_id) AS contributing_series,
       SUM(CASE WHEN next_free_spaces <= 5 THEN 1 ELSE 0 END) AS near_full_events,
       ROUND(100.0 * SUM(CASE WHEN next_free_spaces <= 5 THEN 1 ELSE 0 END)
             / COUNT(*), 2) AS near_full_event_pct
FROM reading_pairs
WHERE free_spaces > 5
GROUP BY period
ORDER BY MIN(observed_at);

-- 3. What is the trade-off between warning early and warning too often?
-- CROSS JOIN tries each of the three thresholds against the same readings.
-- "Hit rate" asks: of the times we would show a prompt, how often was
-- there a near-full reading next?
-- "Coverage" asks: of all upcoming near-full readings, how many did we flag?
WITH thresholds(prompt_at_free_spaces) AS (
    VALUES (10), (20), (30)
),
counts AS (
    SELECT period, prompt_at_free_spaces,
           MIN(observed_at) AS period_start,
           COUNT(*) AS eligible_readings,
           SUM(CASE WHEN next_free_spaces <= 5 THEN 1 ELSE 0 END) AS events,
           SUM(CASE WHEN free_spaces <= prompt_at_free_spaces THEN 1 ELSE 0 END)
               AS prompts,
           SUM(CASE WHEN free_spaces <= prompt_at_free_spaces
                         AND next_free_spaces <= 5 THEN 1 ELSE 0 END) AS hits
    FROM reading_pairs
    CROSS JOIN thresholds
    WHERE free_spaces > 5
    GROUP BY period, prompt_at_free_spaces
)
SELECT period, prompt_at_free_spaces, eligible_readings,
       events, prompts, hits, prompts - hits AS unconfirmed_prompts,
       events - hits AS missed_events,
       ROUND(100.0 * prompts / eligible_readings, 1) AS prompt_rate_pct,
       ROUND(100.0 * hits / NULLIF(prompts, 0), 1) AS hit_rate_pct,
       ROUND(100.0 * hits / NULLIF(events, 0), 1) AS coverage_pct
FROM counts
ORDER BY period_start, prompt_at_free_spaces;

-- 4. Can you show how a prompt would work using actual source rows?
-- Example chosen after analysis. Useful to explain the calculation, not
-- evidence of how frequently this happens.
SELECT park_id, observed_at, capacity, occupied,
       capacity - occupied AS free_spaces
FROM parking_readings
WHERE park_id = 'BHMEURBRD01'
  AND observed_at IN ('2016-12-01 10:25:43', '2016-12-01 10:58:45')
ORDER BY observed_at;

-- Practice: In query 2, add park_id to SELECT and GROUP BY, and filter
-- to period = 'Dec'. Sort by near_full_events descending. The point is
-- to see why a citywide rule should also be checked per site.
