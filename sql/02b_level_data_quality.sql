-- Purpose : Check `level` vs `level_name` consistency and missing values for
--           levels 0, 27, 29, 31 and for events with no level at all.
--           level_mismatch_count should be 0 if the two identifiers agree.
-- Grain   : 1 row = 1 event_name x level_number
-- Output  : event_count, unique_players, missing_level_value,
--           missing_level_name, level_mismatch_count
-- Source  : firebase-public-project.analytics_153293282.events_*

WITH extracted_events AS (
    SELECT
        user_pseudo_id,
        event_name,
        event_timestamp,

        COALESCE(
            (SELECT SAFE_CAST(value.int_value AS FLOAT64)
             FROM UNNEST(event_params)
             WHERE key = 'level'),

            (SELECT value.double_value
             FROM UNNEST(event_params)
             WHERE key = 'level')
        ) AS level_value,

        (SELECT value.string_value
         FROM UNNEST(event_params)
         WHERE key = 'level_name') AS level_name

    FROM
        `firebase-public-project.analytics_153293282.events_*`

    WHERE
        _TABLE_SUFFIX BETWEEN '20180612' AND '20181003'
        AND event_name IN (
            'level_start',
            'level_end',
            'level_complete',
            'level_fail',
            'level_retry'
        )
),

normalized AS (
    SELECT
        *,
        COALESCE(
            SAFE_CAST(level_value AS INT64),
            SAFE_CAST(REGEXP_EXTRACT(level_name, r'level_(\d+)') AS INT64)
        ) AS level_number
    FROM extracted_events
)

SELECT
    event_name,
    level_number,

    COUNT(*) AS event_count,
    COUNT(DISTINCT user_pseudo_id) AS unique_players,

    COUNTIF(level_value IS NULL) AS missing_level_value,
    COUNTIF(level_name IS NULL) AS missing_level_name,

    COUNTIF(
        level_value IS NOT NULL
        AND level_name IS NOT NULL
        AND SAFE_CAST(
            REGEXP_EXTRACT(level_name, r'level_(\d+)')
            AS INT64
        ) != SAFE_CAST(level_value AS INT64)
    ) AS level_mismatch_count

FROM normalized

WHERE
    level_number IN (0, 27, 29, 31)
    OR level_number IS NULL

GROUP BY
    event_name,
    level_number

ORDER BY
    level_number,
    event_name;
