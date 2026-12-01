-- Purpose : What happens right after a quickplay fail? Replay on the same
--           board within 10 minutes vs 30+ minutes without a quickplay event.
-- Grain   : 1 row = board
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH ev AS (
  SELECT user_pseudo_id, event_name, event_timestamp,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'board') AS board
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN ('level_start_quickplay','level_fail_quickplay',
                       'level_complete_quickplay','level_retry_quickplay')
),
seq AS (
  SELECT *,
    LEAD(event_name)      OVER w AS next_event,
    LEAD(board)           OVER w AS next_board,
    LEAD(event_timestamp) OVER w AS next_ts
  FROM ev
  WINDOW w AS (PARTITION BY user_pseudo_id ORDER BY event_timestamp)
)
SELECT
  board,
  COUNT(*) AS fails,
  COUNTIF(next_board = board
          AND next_event IN ('level_retry_quickplay','level_start_quickplay')
          AND next_ts - event_timestamp < 600000000) AS replayed_within_10min,
  COUNTIF(next_ts IS NULL
          OR next_ts - event_timestamp > 1800000000) AS walked_away_30min
FROM seq
WHERE event_name = 'level_fail_quickplay'
GROUP BY board
ORDER BY board;
