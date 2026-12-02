-- This file is used by build_database.py. The included database is ready to use.
-- Raw rows remain intact. The views show each cleaning and pairing decision.

CREATE INDEX parking_readings_park_time ON parking_readings (park_id, observed_at);

-- Limit this study to BHM-coded series. The source does not provide a map
-- linking other labels, such as "Shopping", to individual car parks.
CREATE VIEW coded_readings AS
SELECT park_id, capacity, occupied, observed_at
FROM parking_readings
WHERE park_id GLOB 'BHM*';

CREATE VIEW distinct_readings AS
SELECT DISTINCT park_id, capacity, occupied, observed_at
FROM coded_readings;

-- Remove conflicting records if a timestamp still has two readings after
-- exact duplicates are removed. This avoids guessing which value is right.
CREATE VIEW unique_snapshots AS
SELECT d.park_id, d.capacity, d.occupied, d.observed_at
FROM distinct_readings AS d
JOIN (
    SELECT park_id, observed_at
    FROM distinct_readings
    GROUP BY park_id, observed_at
    HAVING COUNT(*) = 1
) AS confirmed
    ON d.park_id = confirmed.park_id
    AND d.observed_at = confirmed.observed_at;

CREATE VIEW clean_readings AS
SELECT park_id, capacity, occupied, observed_at,
       capacity - occupied AS free_spaces
FROM unique_snapshots
WHERE capacity > 0
  AND occupied BETWEEN 0 AND capacity;

-- LEAD looks one row ahead within the same car park in timestamp order.
-- Pair with the next valid observation when it is 20–40 minutes away,
-- on the same day, with the same reported capacity.
CREATE VIEW reading_pairs AS
WITH next_readings AS (
    SELECT park_id, capacity, occupied, observed_at, free_spaces,
           LEAD(observed_at) OVER park_time AS next_observed_at,
           LEAD(capacity) OVER park_time AS next_capacity,
           LEAD(free_spaces) OVER park_time AS next_free_spaces
    FROM clean_readings
    WINDOW park_time AS (PARTITION BY park_id ORDER BY observed_at)
)
SELECT park_id, capacity, occupied, observed_at, free_spaces,
       next_observed_at, next_free_spaces,
       CASE WHEN observed_at < '2016-12-01'
            THEN 'Oct-Nov' ELSE 'Dec' END AS period
FROM next_readings
WHERE DATE(next_observed_at) = DATE(observed_at)
  AND capacity = next_capacity
  AND STRFTIME('%s', next_observed_at) - STRFTIME('%s', observed_at)
      BETWEEN 1200 AND 2400;
