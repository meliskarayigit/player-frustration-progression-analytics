-- Purpose : Difficulty by board size, mirroring the level summary.
-- Grain   : 1 row = board
-- Notes   : `resets` = level_reset_quickplay (meaning not documented). Players can appear on several boards.
-- Source  : firebase-public-project.analytics_153293282.events_*

SELECT
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'board') AS board,
  COUNT(DISTINCT user_pseudo_id) AS players_any_event,
  COUNT(DISTINCT IF(event_name = 'level_start_quickplay', user_pseudo_id, NULL)) AS starters,
  COUNT(DISTINCT IF(event_name = 'level_complete_quickplay', user_pseudo_id, NULL)) AS completers,
  COUNT(DISTINCT IF(event_name = 'level_fail_quickplay', user_pseudo_id, NULL)) AS failers,
  COUNTIF(event_name = 'level_start_quickplay') AS starts,
  COUNTIF(event_name = 'level_complete_quickplay') AS completions,
  COUNTIF(event_name = 'level_fail_quickplay') AS failures,
  COUNTIF(event_name = 'level_retry_quickplay') AS retries,
  COUNTIF(event_name = 'level_reset_quickplay') AS resets,
  ROUND(SAFE_DIVIDE(COUNTIF(event_name = 'level_fail_quickplay'),
                    COUNTIF(event_name = 'level_start_quickplay')) * 100, 1) AS fail_events_per_100_starts,
  ROUND(SAFE_DIVIDE(COUNTIF(event_name = 'level_complete_quickplay'),
                    COUNTIF(event_name = 'level_start_quickplay')) * 100, 1) AS complete_events_per_100_starts,
  ROUND(SAFE_DIVIDE(COUNTIF(event_name = 'level_start_quickplay'),
                    COUNT(DISTINCT IF(event_name = 'level_start_quickplay', user_pseudo_id, NULL))), 1) AS starts_per_starter
FROM `firebase-public-project.analytics_153293282.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
  AND event_name IN ('level_start_quickplay','level_complete_quickplay','level_fail_quickplay',
                     'level_retry_quickplay','level_reset_quickplay')
GROUP BY board
ORDER BY board;
