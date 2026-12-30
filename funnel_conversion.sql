-- Stage-to-stage funnel conversion and median time between stages (Snowflake)
WITH stage_events AS (
    SELECT
        entity_id,
        channel,
        MAX(CASE WHEN stage = 'lead_created' THEN event_ts END) AS lead_ts,
        MAX(CASE WHEN stage = 'qualified'    THEN event_ts END) AS qualified_ts,
        MAX(CASE WHEN stage = 'converted'    THEN event_ts END) AS converted_ts
    FROM analytics.fct_funnel_events
    WHERE event_ts >= DATEADD('day', -90, CURRENT_DATE())
    GROUP BY 1, 2
)

SELECT
    channel,
    COUNT(lead_ts) AS total_leads,
    COUNT(qualified_ts) AS qualified_leads,
    COUNT(converted_ts) AS converted_leads,
    ROUND(COUNT(qualified_ts) * 100.0 / NULLIF(COUNT(lead_ts), 0), 2) AS lead_to_qual_pct,
    ROUND(COUNT(converted_ts) * 100.0 / NULLIF(COUNT(qualified_ts), 0), 2) AS qual_to_conv_pct,
    ROUND(MEDIAN(DATEDIFF('hour', lead_ts, qualified_ts)), 1) AS median_hrs_to_qualify,
    ROUND(MEDIAN(DATEDIFF('hour', qualified_ts, converted_ts)), 1) AS median_hrs_to_convert
FROM stage_events
GROUP BY 1
ORDER BY total_leads DESC;
