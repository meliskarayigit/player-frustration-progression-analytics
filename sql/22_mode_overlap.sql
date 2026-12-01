-- Purpose : How many players use progressive mode only, quickplay only, or both?
-- Grain   : 1 row = mode combination
-- Notes   : Players with at least one level start in either mode.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH p AS (
  SELECT user_pseudo_id,
    MAX(IF(event_name = 'level_start', 1, 0)) AS progressive,
    MAX(IF(event_name = 'level_start_quickplay', 1, 0)) AS quickplay
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN ('level_start','level_start_quickplay')
  GROUP BY 1
)
SELECT
  CASE WHEN progressive = 1 AND quickplay = 1 THEN 'both'
       WHEN progressive = 1 THEN 'progressive only'
       ELSE 'quickplay only' END AS mode_group,
  COUNT(*) AS players
FROM p
GROUP BY 1
ORDER BY players DESC;
