-- Purpose : Which parameters do level events carry, and in which value type
--           (string / int / double)? Shows that `level` is stored as int or
--           double depending on the event, and that `level_name` is missing
--           on part of the events.
-- Grain   : 1 row = 1 event_name x parameter
-- Output  : occurrences, unique_players, string/int/double counts, 5 sample values
-- Source  : firebase-public-project.analytics_153293282.events_*

SELECT
    event_name,
    param.key AS parameter_name,
    COUNT(*) AS occurrences,
    COUNT(DISTINCT user_pseudo_id) AS unique_players,

    COUNTIF(param.value.string_value IS NOT NULL) AS string_count,
    COUNTIF(param.value.int_value IS NOT NULL) AS integer_count,
    COUNTIF(param.value.double_value IS NOT NULL) AS double_count,

    ARRAY_AGG(
        DISTINCT COALESCE(
            param.value.string_value,
            CAST(param.value.int_value AS STRING),
            CAST(param.value.double_value AS STRING)
        )
        IGNORE NULLS
        LIMIT 5
    ) AS sample_values

FROM
    `firebase-public-project.analytics_153293282.events_*`,
    UNNEST(event_params) AS param

WHERE
    _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
    AND event_name IN (
        'level_start',
        'level_end',
        'level_complete',
        'level_fail',
        'level_retry',
        'level_start_quickplay',
        'level_end_quickplay',
        'level_complete_quickplay',
        'level_fail_quickplay',
        'level_retry_quickplay'
    )

GROUP BY
    event_name,
    parameter_name

ORDER BY
    event_name,
    occurrences DESC;
