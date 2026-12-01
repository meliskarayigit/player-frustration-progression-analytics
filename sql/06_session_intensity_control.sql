-- Purpose : Hold session size fixed and compare players with a high vs low
--           share of fails on the first-fail day. Tests whether fail share
--           itself predicts next-day return, or only how much was played.
-- Grain   : 1 row = session_size x fail_share
-- Output  : player_levels (n), pct_active_d1
-- Notes   : "Session" = starts and fails on that level on the first-fail day.
--           First-fail days with no logged level_start get their own bucket
--           ('0) no start logged') instead of falling into 'low fail share'.
--           Do not interpret cells with n < 30.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH ev AS (
  SELECT user_pseudo_id, event_name, PARSE_DATE('%Y%m%d', event_date) AS d,
    COALESCE(
      (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'level'),
      SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'level') AS INT64)
    ) AS level_number
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
),
active_days AS (SELECT DISTINCT user_pseudo_id, d FROM ev),
first_fail AS (
  SELECT user_pseudo_id, level_number, MIN(d) AS day0
  FROM ev WHERE event_name = 'level_fail' AND level_number BETWEEN 1 AND 30
  GROUP BY 1, 2
),
day0_stats AS (
  SELECT f.user_pseudo_id, f.level_number, f.day0,
         COUNTIF(e.event_name = 'level_start') AS starts,
         COUNTIF(e.event_name = 'level_fail') AS fails
  FROM first_fail f
  JOIN ev e ON e.user_pseudo_id = f.user_pseudo_id
           AND e.level_number = f.level_number AND e.d = f.day0
  WHERE f.day0 <= DATE '2018-10-02'
  GROUP BY 1, 2, 3
)
SELECT
  CASE WHEN starts = 0 THEN '0) no start logged'
       WHEN starts <= 2 THEN 'a) 1-2 starts'
       WHEN starts <= 5 THEN 'b) 3-5 starts'
       ELSE 'c) 6+ starts' END AS session_size,
  CASE WHEN starts = 0 THEN 'n/a'
       WHEN SAFE_DIVIDE(fails, starts) >= 0.5 THEN 'high fail share'
       ELSE 'low fail share' END AS fail_share,
  COUNT(*) AS player_levels,
  ROUND(100 * AVG(IF(a.user_pseudo_id IS NOT NULL, 1, 0)), 1) AS pct_active_d1
FROM day0_stats s
LEFT JOIN active_days a
  ON a.user_pseudo_id = s.user_pseudo_id AND a.d = DATE_ADD(s.day0, INTERVAL 1 DAY)
GROUP BY 1, 2
ORDER BY 1, 2;
