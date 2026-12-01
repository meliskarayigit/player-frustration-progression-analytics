-- Purpose : Does fail share predict next-day return once session size is held
--           fixed? Same logic as sql/06, with quickplay events. Unit = player
--           (first quickplay-fail day), so rows are independent.
-- Grain   : 1 row = session_size x fail_share
-- Notes   : First-fail day = first day with a level_fail_quickplay. Cells with n < 30 are not interpreted.
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH ev AS (
  SELECT user_pseudo_id, event_name, PARSE_DATE('%Y%m%d', event_date) AS d
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
),
active_days AS (SELECT DISTINCT user_pseudo_id, d FROM ev),
first_fail AS (
  SELECT user_pseudo_id, MIN(d) AS day0
  FROM ev WHERE event_name = 'level_fail_quickplay'
  GROUP BY 1
),
day0_stats AS (
  SELECT f.user_pseudo_id, f.day0,
         COUNTIF(e.event_name = 'level_start_quickplay') AS starts,
         COUNTIF(e.event_name = 'level_fail_quickplay') AS fails
  FROM first_fail f
  JOIN ev e ON e.user_pseudo_id = f.user_pseudo_id AND e.d = f.day0
  WHERE f.day0 <= DATE '2018-10-02'
  GROUP BY 1, 2
)
SELECT
  CASE WHEN starts = 0 THEN '0) no start logged'
       WHEN starts <= 2 THEN 'a) 1-2 starts'
       WHEN starts <= 5 THEN 'b) 3-5 starts'
       WHEN starts <= 10 THEN 'c) 6-10 starts'
       ELSE 'd) 11+ starts' END AS session_size,
  CASE WHEN starts = 0 THEN 'n/a'
       WHEN SAFE_DIVIDE(fails, starts) >= 0.5 THEN 'high fail share'
       ELSE 'low fail share' END AS fail_share,
  COUNT(*) AS players,
  ROUND(100 * AVG(IF(a.user_pseudo_id IS NOT NULL, 1, 0)), 1) AS pct_active_d1
FROM day0_stats s
LEFT JOIN active_days a
  ON a.user_pseudo_id = s.user_pseudo_id AND a.d = DATE_ADD(s.day0, INTERVAL 1 DAY)
GROUP BY 1, 2
ORDER BY 1, 2;
