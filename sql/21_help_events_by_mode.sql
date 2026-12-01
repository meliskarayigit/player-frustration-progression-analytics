-- Purpose : Test the hypothesis that extra-step events with level 0 belong to
--           quickplay. For each help event, find the player's latest level
--           event (progressive or quickplay) in the 10 minutes before it.
-- Grain   : 1 row = help event x level_is_zero x mode of the latest level event
-- Notes   : Used to show that extra-step events with level 0 belong to quickplay. Events with identical timestamps have no deterministic order.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH ev AS (
  SELECT user_pseudo_id, event_name, event_timestamp,
    CASE
      WHEN event_name = 'no_more_extra_steps'
        THEN (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'value')
      WHEN event_name = 'use_extra_steps'
        THEN SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'item_name') AS INT64)
    END AS level_guess,
    CASE WHEN event_name LIKE 'level_%quickplay' THEN 'quickplay'
         WHEN event_name LIKE 'level_%' THEN 'progressive' END AS mode
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN (
      'level_start','level_end','level_complete','level_fail','level_retry','level_reset',
      'level_start_quickplay','level_end_quickplay','level_complete_quickplay',
      'level_fail_quickplay','level_retry_quickplay','level_reset_quickplay',
      'no_more_extra_steps','use_extra_steps')
),
marked AS (
  SELECT *,
    LAST_VALUE(mode IGNORE NULLS) OVER w AS prev_mode,
    LAST_VALUE(IF(mode IS NOT NULL, event_timestamp, NULL) IGNORE NULLS) OVER w AS prev_mode_ts
  FROM ev
  WINDOW w AS (PARTITION BY user_pseudo_id ORDER BY event_timestamp
               ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING)
)
SELECT
  event_name,
  COALESCE(level_guess = 0, FALSE) AS level_is_zero,
  IF(prev_mode_ts IS NOT NULL AND event_timestamp - prev_mode_ts <= 600000000,
     prev_mode, 'none within 10 min') AS latest_level_event_mode,
  COUNT(*) AS events
FROM marked
WHERE event_name IN ('no_more_extra_steps','use_extra_steps')
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;
