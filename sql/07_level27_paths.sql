-- Purpose : How did players reach level 27? Did they complete level 26
--           first, touch it without completing, or never have a level-26
--           event before? Tests whether the level funnel is linear.
-- Grain   : 1 row = path_to_27 x platform
-- Output  : players, avg_starts, avg_fails, median_fails, pct_completed_27
-- Notes   : pct_completed_27 uses all players with a level-27 event as the
--           denominator (733), not only those with a level_start (731).
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH ev AS (
  SELECT
    user_pseudo_id, event_name, event_timestamp, platform,
    COALESCE(
      (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'level'),
      SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'level') AS INT64)
    ) AS level_number
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN ('level_start','level_fail','level_complete','level_retry')
),
p27 AS (
  SELECT
    user_pseudo_id,
    ANY_VALUE(platform) AS platform,
    MIN(event_timestamp) AS first_27_ts,
    COUNTIF(event_name = 'level_start')    AS starts_27,
    COUNTIF(event_name = 'level_fail')     AS fails_27,
    COUNTIF(event_name = 'level_complete') AS completes_27
  FROM ev
  WHERE level_number = 27
  GROUP BY 1
),
prev AS (
  SELECT
    p.user_pseudo_id,
    COUNTIF(e.level_number = 26 AND e.event_name = 'level_complete'
            AND e.event_timestamp < p.first_27_ts) AS completed_26_before,
    COUNTIF(e.level_number = 26
            AND e.event_timestamp < p.first_27_ts) AS any_26_before
  FROM p27 p
  JOIN ev e USING (user_pseudo_id)
  GROUP BY 1
)
SELECT
  CASE WHEN completed_26_before > 0 THEN '1) completed 26 before'
       WHEN any_26_before > 0       THEN '2) touched 26, no completion'
       ELSE '3) no level 26 events before' END AS path_to_27,
  platform,
  COUNT(*) AS players,
  ROUND(AVG(starts_27), 1) AS avg_starts,
  ROUND(AVG(fails_27), 1)  AS avg_fails,
  APPROX_QUANTILES(fails_27, 100)[OFFSET(50)] AS median_fails,
  ROUND(100 * COUNTIF(completes_27 > 0) / COUNT(*), 1) AS pct_completed_27
FROM p27
JOIN prev USING (user_pseudo_id)
GROUP BY 1, 2
ORDER BY 1, 2;
