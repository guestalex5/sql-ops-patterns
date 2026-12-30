-- Daily queue aging and rolling 7-day SLA attainment (Snowflake)
WITH daily_tickets AS (
    SELECT
        DATE_TRUNC('day', created_at)::DATE AS created_date,
        queue_name,
        ticket_id,
        DATEDIFF('hour', created_at, COALESCE(resolved_at, CURRENT_TIMESTAMP())) AS age_hours,
        CASE
            WHEN resolved_at IS NOT NULL AND DATEDIFF('hour', created_at, resolved_at) <= 24 THEN 1
            ELSE 0
        END AS met_sla_24h,
        CASE WHEN resolved_at IS NULL THEN 1 ELSE 0 END AS is_open
    FROM analytics.fct_ops_queue
    WHERE created_at >= DATEADD('day', -60, CURRENT_DATE())
),

daily_rollup AS (
    SELECT
        created_date,
        queue_name,
        COUNT(*) AS total_volume,
        SUM(is_open) AS open_backlog,
        SUM(CASE WHEN is_open = 1 AND age_hours > 24 THEN 1 ELSE 0 END) AS overdue_open,
        ROUND(AVG(met_sla_24h) * 100.0, 2) AS daily_sla_pct
    FROM daily_tickets
    GROUP BY 1, 2
)

SELECT
    created_date,
    queue_name,
    total_volume,
    open_backlog,
    overdue_open,
    daily_sla_pct,
    ROUND(
        AVG(daily_sla_pct) OVER (
            PARTITION BY queue_name
            ORDER BY created_date
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ), 2
    ) AS rolling_7d_sla_pct
FROM daily_rollup
ORDER BY created_date DESC, queue_name;
