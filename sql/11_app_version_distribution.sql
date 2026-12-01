-- Purpose : Which app versions are in the data, and when do they appear?
-- Grain   : 1 row = platform x app version
-- Output  : players, events, first_date, last_date
-- Notes   : Android is dominated by one version; on iOS one version first
--           appears mid-window. Version effects are not analyzed.
-- Source  : firebase-public-project.analytics_153293282.events_*

SELECT
  platform, app_info.version AS app_version,
  COUNT(DISTINCT user_pseudo_id) AS players, COUNT(*) AS events,
  MIN(event_date) AS first_date, MAX(event_date) AS last_date
FROM `firebase-public-project.analytics_153293282.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
GROUP BY 1, 2
ORDER BY platform, first_date;
