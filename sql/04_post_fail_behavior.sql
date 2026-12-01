-- Purpose : What happens right after a fail? Replay of the same level within
--           10 minutes vs 30+ minutes without any level event.
-- Grain   : 1 row = 1 level (1-30)
-- Output  : fails, retried_within_10min, walked_away_30min
-- Notes   : Based on the order of level events only. "walked_away_30min"
--           means no level activity for 30+ minutes (or no later level event
--           at all); a player browsing menus is counted as away. Events with
--           identical timestamps have no deterministic order.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH ev AS (
  SELECT
    user_pseudo_id, event_name, event_timestamp,
    COALESCE(
      (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'level'),
      SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'level') AS INT64)
    ) AS level_number
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN ('level_start','level_fail','level_complete','level_retry')
),
seq AS (
  SELECT *,
    LEAD(event_name)      OVER w AS next_event,
    LEAD(level_number)    OVER w AS next_level,
    LEAD(event_timestamp) OVER w AS next_ts
  FROM ev
  WINDOW w AS (PARTITION BY user_pseudo_id ORDER BY event_timestamp)
)
SELECT
  level_number,
  COUNT(*) AS fails,
  COUNTIF(next_level = level_number
          AND next_event IN ('level_retry','level_start')
          AND next_ts - event_timestamp < 600000000) AS retried_within_10min,
  COUNTIF(next_ts IS NULL
          OR next_ts - event_timestamp > 1800000000) AS walked_away_30min
FROM seq
WHERE event_name = 'level_fail' AND level_number BETWEEN 1 AND 30
GROUP BY level_number
ORDER BY level_number;
