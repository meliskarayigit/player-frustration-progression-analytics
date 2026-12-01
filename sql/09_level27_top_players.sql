-- Purpose : Who are the 10 players with the most level-27 fails? Looping bot /
--           stuck loop, or loyal players returning over many days?
-- Grain   : 1 row = 1 player (top 10)
-- Output  : platform, app_version, fails_27, completes_27, days_on_27
-- Notes   : platform / app_version use ANY_VALUE, so a player who updated
--           the app may show either version.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH f AS (
  SELECT user_pseudo_id,
         ANY_VALUE(platform) AS platform,
         ANY_VALUE(app_info.version) AS app_version,
         COUNTIF(event_name = 'level_fail') AS fails_27,
         COUNTIF(event_name = 'level_complete') AS completes_27,
         COUNT(DISTINCT event_date) AS days_on_27
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN ('level_start','level_fail','level_complete','level_retry')
    AND COALESCE(
          (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'level'),
          SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'level') AS INT64)
        ) = 27
  GROUP BY 1
)
SELECT * FROM f ORDER BY fails_27 DESC LIMIT 10;
