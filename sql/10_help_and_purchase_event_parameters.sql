-- Purpose : Which parameters do the in-game "help" and purchase events carry
--           (extra steps, rewarded ads, virtual currency, in-app purchase)?
-- Grain   : 1 row = 1 event_name x parameter
-- Output  : occurrences, unique_players, string/int/double counts, 5 sample values
-- Notes   : Shows that price/value are integer micro-units, that currencies are
--           mixed, that `validated` is present on only part of the purchases,
--           and that item_name / value on the extra-step events look like level
--           numbers (checked in 14).
-- Source  : firebase-public-project.analytics_153293282.events_*

SELECT
  event_name, param.key AS parameter_name,
  COUNT(*) AS occurrences, COUNT(DISTINCT user_pseudo_id) AS unique_players,
  COUNTIF(param.value.string_value IS NOT NULL) AS string_count,
  COUNTIF(param.value.int_value IS NOT NULL) AS integer_count,
  COUNTIF(param.value.double_value IS NOT NULL) AS double_count,
  ARRAY_AGG(DISTINCT COALESCE(param.value.string_value,
      CAST(param.value.int_value AS STRING),
      CAST(param.value.double_value AS STRING)) IGNORE NULLS LIMIT 5) AS sample_values
FROM `firebase-public-project.analytics_153293282.events_*`,
     UNNEST(event_params) AS param
WHERE _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
  AND event_name IN ('in_app_purchase','use_extra_steps','no_more_extra_steps',
                     'spend_virtual_currency','ad_reward')
GROUP BY 1, 2
ORDER BY 1, occurrences DESC;
