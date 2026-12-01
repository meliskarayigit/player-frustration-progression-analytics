-- Purpose : Which experiment-like user properties exist (firebase_exp_*,
--           initial_extra_steps, ad_frequency) and how are players spread
--           across their values, per platform?
-- Grain   : 1 row = property x value x platform
-- Output  : players
-- Notes   : A player can show several values over time, so counts across
--           values can exceed the number of players. See 13 for stability.
-- Source  : firebase-public-project.analytics_153293282.events_*

SELECT
  up.key AS property,
  COALESCE(up.value.string_value, CAST(up.value.int_value AS STRING)) AS val,
  platform,
  COUNT(DISTINCT user_pseudo_id) AS players
FROM `firebase-public-project.analytics_153293282.events_*`,
     UNNEST(user_properties) AS up
WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
  AND (up.key LIKE 'firebase_exp_%'
       OR up.key IN ('initial_extra_steps','ad_frequency'))
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;
