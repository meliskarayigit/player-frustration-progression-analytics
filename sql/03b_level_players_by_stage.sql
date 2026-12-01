-- Purpose : Player-level counts per level: who started, who completed, who failed.
--           Use `starters` as the denominator for player-level completion.
-- Grain   : 1 row = 1 level (1-30)
-- Output  : starters, completers, failers (distinct players)
-- Notes   : completers / failers are not restricted to players with a
--           recorded level_start, so ratios are approximate.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH ev AS (
  SELECT user_pseudo_id, event_name,
    COALESCE(
      (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'level'),
      SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'level') AS INT64)
    ) AS level_number
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN ('level_start','level_complete','level_fail')
)
SELECT
  level_number,
  COUNT(DISTINCT IF(event_name = 'level_start', user_pseudo_id, NULL)) AS starters,
  COUNT(DISTINCT IF(event_name = 'level_complete', user_pseudo_id, NULL)) AS completers,
  COUNT(DISTINCT IF(event_name = 'level_fail', user_pseudo_id, NULL)) AS failers
FROM ev
WHERE level_number BETWEEN 1 AND 30
GROUP BY 1
ORDER BY 1;
