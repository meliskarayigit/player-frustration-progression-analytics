-- Purpose : Do players with more fails on a level come back more or less?
--           Split by how many days the player was already active before.
-- Grain   : 1 row = activity_tier x fail_bucket
-- Output  : player_levels (n), pct_active_d1, pct_active_d1_7
-- Notes   : Unit is player x level (a player can appear several times).
--           Fails are counted ONLY on the first-fail day, so later days
--           do not leak into the bucket. Observations from the last 7 days
--           are excluded so the 7-day window is fully observed. Tiers are
--           counted from the start of the data window, so "first day in
--           window" mixes new players and long-time players. Do not
--           interpret cells with n < 30.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH ev AS (
  SELECT
    user_pseudo_id, event_name,
    PARSE_DATE('%Y%m%d', event_date) AS d,
    COALESCE(
      (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'level'),
      SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'level') AS INT64)
    ) AS level_number
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
),
active_days AS (
  SELECT DISTINCT user_pseudo_id, d FROM ev
),
fails AS (
  SELECT user_pseudo_id, level_number, d AS first_fail_day, COUNT(*) AS fails
  FROM ev
  WHERE event_name = 'level_fail' AND level_number BETWEEN 1 AND 30
  GROUP BY 1, 2, 3
  QUALIFY d = MIN(d) OVER (PARTITION BY user_pseudo_id, level_number)
),
fails_ctx AS (
  SELECT
    f.*,
    (SELECT COUNT(*) FROM active_days a
      WHERE a.user_pseudo_id = f.user_pseudo_id AND a.d < f.first_fail_day) AS prior_active_days
  FROM fails f
  WHERE f.first_fail_day <= DATE '2018-09-25'
)
SELECT
  CASE WHEN prior_active_days = 0 THEN 'a) first day in window'
       WHEN prior_active_days <= 3 THEN 'b) 1-3 prior days'
       WHEN prior_active_days <= 10 THEN 'c) 4-10 prior days'
       ELSE 'd) 10+ prior days' END AS activity_tier,
  CASE WHEN fails >= 5 THEN '5+ fails'
       WHEN fails >= 3 THEN '3-4 fails'
       ELSE '1-2 fails' END AS fail_bucket,
  COUNT(*) AS player_levels,
  ROUND(100 * AVG(IF(EXISTS(
    SELECT 1 FROM active_days a
    WHERE a.user_pseudo_id = fails_ctx.user_pseudo_id
      AND a.d = DATE_ADD(first_fail_day, INTERVAL 1 DAY)), 1, 0)), 1) AS pct_active_d1,
  ROUND(100 * AVG(IF(EXISTS(
    SELECT 1 FROM active_days a
    WHERE a.user_pseudo_id = fails_ctx.user_pseudo_id
      AND a.d BETWEEN DATE_ADD(first_fail_day, INTERVAL 1 DAY)
                  AND DATE_ADD(first_fail_day, INTERVAL 7 DAY)), 1, 0)), 1) AS pct_active_d1_7
FROM fails_ctx
GROUP BY 1, 2
ORDER BY 1, 2;
