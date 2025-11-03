-- ========================================
-- LJWX Stock AI 2.0 - 数据库性能优化脚本
-- 创建时间: 2025-11-03
-- 版本: v2.0.0
-- 描述: 性能优化、索引管理、查询优化
-- ========================================

\c stock_ai;

-- ========================================
-- 1. 高级索引策略
-- ========================================

-- 复合索引优化
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_stock_daily_symbol_date_range
ON stock_data.t_stock_daily (symbol, trade_date DESC)
WHERE trade_date >= CURRENT_DATE - INTERVAL '2 years';

-- 部分索引（Partial Indexes）
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_stock_daily_active_symbols
ON stock_data.t_stock_daily (trade_date DESC, close, volume)
WHERE symbol IN (
    SELECT symbol FROM stock_data.t_stock_info
    WHERE is_active = TRUE
    AND market_cap > 1000000000  -- 市值超过10亿的股票
);

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_ai_recommend_high_score
ON stock_data.t_ai_recommend (run_id, score DESC)
WHERE score >= 7.0;

-- 表达式索引
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_stock_daily_return_calc
ON stock_data.t_stock_daily (symbol, trade_date, (close / LAG(close) OVER (PARTITION BY symbol ORDER BY trade_date)))
WHERE trade_date >= CURRENT_DATE - INTERVAL '1 year';

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_financial_report_year_quarter
ON stock_data.t_financial_report (symbol, EXTRACT(YEAR FROM report_date), EXTRACT(QUARTER FROM report_date));

-- ========================================
-- 2. 查询优化视图
-- ========================================

-- 股票最新价格视图（优化查询性能）
CREATE OR REPLACE VIEW stock_data.v_latest_prices AS
WITH latest_prices AS (
    SELECT DISTINCT ON (symbol)
        symbol, close, volume, trade_date, updated_at
    FROM stock_data.t_stock_daily
    WHERE trade_date <= CURRENT_DATE
    ORDER BY symbol, trade_date DESC
)
SELECT
    lp.symbol,
    si.name,
    lp.close as latest_price,
    lp.volume as latest_volume,
    lp.trade_date as latest_date,
    lp.updated_at,
    si.market_cap,
    si.pe_ratio,
    si.industry
FROM latest_prices lp
JOIN stock_data.t_stock_info si ON lp.symbol = si.symbol
WHERE si.is_active = TRUE;

-- 股票价格变化视图
CREATE OR REPLACE VIEW stock_data.v_price_changes AS
SELECT
    symbol,
    trade_date,
    close,
    LAG(close, 1) OVER (PARTITION BY symbol ORDER BY trade_date) as prev_close,
    (close - LAG(close, 1) OVER (PARTITION BY symbol ORDER BY trade_date)) /
    LAG(close, 1) OVER (PARTITION BY symbol ORDER BY trade_date) as daily_return,
    LAG(close, 5) OVER (PARTITION BY symbol ORDER BY trade_date) as close_5d_ago,
    (close - LAG(close, 5) OVER (PARTITION BY symbol ORDER BY trade_date)) /
    LAG(close, 5) OVER (PARTITION BY symbol ORDER BY trade_date) as return_5d,
    LAG(close, 20) OVER (PARTITION BY symbol ORDER BY trade_date) as close_20d_ago,
    (close - LAG(close, 20) OVER (PARTITION BY symbol ORDER BY trade_date)) /
    LAG(close, 20) OVER (PARTITION BY symbol ORDER BY trade_date) as return_20d
FROM stock_data.t_stock_daily
WHERE trade_date >= CURRENT_DATE - INTERVAL '6 months';

-- 技术指标计算视图
CREATE OR REPLACE VIEW analytics.v_technical_indicators AS
WITH moving_averages AS (
    SELECT
        symbol,
        trade_date,
        close,
        AVG(close) OVER (PARTITION BY symbol ORDER BY trade_date ROWS BETWEEN 19 PRECEDING AND CURRENT ROW) as ma_20,
        AVG(close) OVER (PARTITION BY symbol ORDER BY trade_date ROWS BETWEEN 49 PRECEDING AND CURRENT ROW) as ma_50,
        AVG(close) OVER (PARTITION BY symbol ORDER BY trade_date ROWS BETWEEN 199 PRECEDING AND CURRENT ROW) as ma_200
    FROM stock_data.t_stock_daily
    WHERE trade_date >= CURRENT_DATE - INTERVAL '1 year'
),
volatility AS (
    SELECT
        symbol,
        trade_date,
        close,
        STDDEV(close) OVER (PARTITION BY symbol ORDER BY trade_date ROWS BETWEEN 19 PRECEDING AND CURRENT ROW) as volatility_20d
    FROM stock_data.t_stock_daily
    WHERE trade_date >= CURRENT_DATE - INTERVAL '1 year'
)
SELECT
    ma.symbol,
    ma.trade_date,
    ma.close,
    ma.ma_20,
    ma.ma_50,
    ma.ma_200,
    CASE
        WHEN ma.close > ma.ma_20 THEN 'ABOVE_MA20'
        ELSE 'BELOW_MA20'
    END as ma20_signal,
    CASE
        WHEN ma.ma_20 > ma.ma_50 THEN 'MA20_ABOVE_MA50'
        ELSE 'MA20_BELOW_MA50'
    END as ma_trend,
    vol.volatility_20d,
    CASE
        WHEN vol.volatility_20d > (SELECT PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY volatility_20d) FROM volatility WHERE trade_date >= CURRENT_DATE - INTERVAL '30 days') THEN 'HIGH_VOLATILITY'
        ELSE 'NORMAL_VOLATILITY'
    END as volatility_level
FROM moving_averages ma
JOIN volatility vol ON ma.symbol = vol.symbol AND ma.trade_date = vol.trade_date;

-- ========================================
-- 3. 分区表管理优化
-- ========================================

-- 自动创建分区函数（月度）
CREATE OR REPLACE FUNCTION stock_data.create_monthly_partitions()
RETURNS VOID AS $$
DECLARE
    i INTEGER;
    partition_name TEXT;
    start_date DATE;
    end_date DATE;
    sql TEXT;
BEGIN
    -- 为未来3个月创建分区
    FOR i IN 0..2 LOOP
        start_date := date_trunc('month', CURRENT_DATE + (i || ' months')::INTERVAL);
        end_date := start_date + INTERVAL '1 month';
        partition_name := 't_stock_daily_' || to_char(start_date, 'YYYY_MM');

        sql := format('CREATE TABLE IF NOT EXISTS stock_data.%I PARTITION OF stock_data.t_stock_daily
                        FOR VALUES FROM (%L) TO (%L)',
                       partition_name, start_date, end_date);
        EXECUTE sql;

        -- 为新分区创建索引
        sql := format('CREATE INDEX IF NOT EXISTS %I ON stock_data.%I (symbol, trade_date DESC)',
                       'idx_' || partition_name || '_symbol_date', partition_name);
        EXECUTE sql;

        sql := format('CREATE INDEX IF NOT EXISTS %I ON stock_data.%I (trade_date) WHERE trade_date >= %L',
                       'idx_' || partition_name || '_trade_date', partition_name, start_date);
        EXECUTE sql;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- 分区数据清理函数
CREATE OR REPLACE FUNCTION stock_data.cleanup_old_partitions(
    p_retention_months INTEGER DEFAULT 36
) RETURNS TEXT AS $$
DECLARE
    cleanup_count INTEGER := 0;
    partition_name TEXT;
    cutoff_date DATE;
    sql TEXT;
BEGIN
    cutoff_date := date_trunc('month', CURRENT_DATE - INTERVAL '1 month') - INTERVAL (p_retention_months || ' months')::INTERVAL;

    -- 获取需要删除的分区
    FOR partition_name IN
        SELECT tablename
        FROM pg_tables
        WHERE schemaname = 'stock_data'
        AND tablename LIKE 't_stock_daily_%'
        AND to_date(substring(tablename from 13), 'YYYY_MM') < cutoff_date
    LOOP
        sql := format('DROP TABLE IF EXISTS stock_data.%I', partition_name);
        EXECUTE sql;
        cleanup_count := cleanup_count + 1;
    END LOOP;

    RETURN format('已删除 %s 个旧分区', cleanup_count);
END;
$$ LANGUAGE plpgsql;

-- ========================================
-- 4. 统计信息管理
-- ========================================

-- 更新统计信息函数
CREATE OR REPLACE FUNCTION stock_data.update_table_statistics(
    p_table_name TEXT DEFAULT NULL
) RETURNS VOID AS $$
DECLARE
    sql TEXT;
    table_record RECORD;
BEGIN
    IF p_table_name IS NOT NULL THEN
        -- 更新指定表的统计信息
        sql := format('ANALYZE stock_data.%I', p_table_name);
        EXECUTE sql;
        RAISE NOTICE '已更新表 % 的统计信息', p_table_name;
    ELSE
        -- 更新所有表的统计信息
        FOR table_record IN
            SELECT tablename
            FROM pg_tables
            WHERE schemaname = 'stock_data'
        LOOP
            sql := format('ANALYZE stock_data.%I', table_record.tablename);
            EXECUTE sql;
        END LOOP;
        RAISE NOTICE '已更新所有表的统计信息';
    END IF;
END;
$$ LANGUAGE plpgsql;

-- 自动统计信息更新（定时任务）
CREATE OR REPLACE FUNCTION stock_data.auto_update_statistics()
RETURNS VOID AS $$
BEGIN
    -- 更新大表的统计信息
    PERFORM stock_data.update_table_statistics('t_stock_daily');
    PERFORM stock_data.update_table_statistics('t_stock_minute');
    PERFORM stock_data.update_table_statistics('t_ai_recommend');
    PERFORM stock_data.update_table_statistics('t_backtest_result');

    -- 更新审计表统计信息
    PERFORM stock_data.update_table_statistics('t_run_trace');
    PERFORM stock_data.update_table_statistics('t_run_audit');
END;
$$ LANGUAGE plpgsql;

-- ========================================
-- 5. 查询性能分析工具
-- ========================================

-- 慢查询监控函数
CREATE OR REPLACE FUNCTION analytics.monitor_slow_queries(
    p_threshold_ms INTEGER DEFAULT 1000
) RETURNS TABLE (
    query_hash VARCHAR(64),
    avg_duration_ms DECIMAL(10,2),
    max_duration_ms INTEGER,
    execution_count BIGINT,
    total_duration_ms DECIMAL(12,2),
    sample_query TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        query_hash,
        AVG(mean_exec_time) as avg_duration_ms,
        MAX(max_exec_time) as max_duration_ms,
        SUM(calls) as execution_count,
        SUM(total_exec_time) as total_duration_ms,
        LEFT(query, 200) as sample_query
    FROM pg_stat_statements
    WHERE mean_exec_time > p_threshold_ms
    AND calls > 10
    GROUP BY query_hash, LEFT(query, 200)
    ORDER BY avg_duration_ms DESC
    LIMIT 20;
END;
$$ LANGUAGE plpgsql;

-- 索引使用情况分析
CREATE OR REPLACE FUNCTION analytics.analyze_index_usage()
RETURNS TABLE (
    schema_name TEXT,
    table_name TEXT,
    index_name TEXT,
    usage_count BIGINT,
    index_size_mb DECIMAL(10,2),
    last_used TIMESTAMP,
    efficiency_rating TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        n.nspname as schema_name,
        c.relname as table_name,
        i.relname as index_name,
        COALESCE(ps.idx_scan, 0) as usage_count,
        pg_size_pretty(pg_relation_size(i.oid)) as index_size_mb,
        pg_stat_get_last_vacuum_time(i.oid) as last_used,
        CASE
            WHEN COALESCE(ps.idx_scan, 0) = 0 THEN 'UNUSED'
            WHEN COALESCE(ps.idx_scan, 0) < 10 THEN 'LOW_USAGE'
            WHEN COALESCE(ps.idx_scan, 0) < 100 THEN 'MEDIUM_USAGE'
            ELSE 'HIGH_USAGE'
        END as efficiency_rating
    FROM pg_index x
    JOIN pg_class i ON i.oid = x.indexrelid
    JOIN pg_class c ON c.oid = x.indrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    LEFT JOIN pg_stat_user_indexes ps ON ps.schemaname = n.nspname AND ps.relname = c.relname AND ps.indexrelname = i.relname
    WHERE n.nspname IN ('stock_data', 'analytics', 'audit')
    AND NOT x.indisunique
    ORDER BY COALESCE(ps.idx_scan, 0) ASC;
END;
$$ LANGUAGE plpgsql;

-- ========================================
-- 6. 缓存优化策略
-- ========================================

-- Materialized View 刷新策略
CREATE OR REPLACE FUNCTION analytics.refresh_key_materialized_views()
RETURNS VOID AS $$
BEGIN
    -- 刷新热门股票统计
    REFRESH MATERIALIZED VIEW CONCURRENTLY analytics.mv_popular_stocks;

    -- 刷新系统状态视图
    -- REFRESH MATERIALIZED VIEW CONCURRENTLY analytics.mv_system_status;

    RAISE NOTICE '关键物化视图已刷新';
END;
$$ LANGUAGE plpgsql;

-- 缓存预热函数
CREATE OR REPLACE FUNCTION stock_data.warmup_cache()
RETURNS VOID AS $$
BEGIN
    -- 预热热门股票数据
    PERFORM 1 FROM stock_data.v_latest_prices LIMIT 100;

    -- 预热技术指标
    PERFORM 1 FROM analytics.v_technical_indicators LIMIT 100;

    -- 预热价格变化数据
    PERFORM 1 FROM stock_data.v_price_changes WHERE trade_date >= CURRENT_DATE - INTERVAL '7 days' LIMIT 1000;

    RAISE NOTICE '缓存预热完成';
END;
$$ LANGUAGE plpgsql;

-- ========================================
-- 7. 连接池和配置优化
-- ========================================

-- 性能配置建议
DO $$
BEGIN
    -- 显示当前性能配置
    RAISE NOTICE '=== 当前性能配置 ===';
    RAISE NOTICE 'shared_buffers: % MB', (SELECT setting::int / 1024 FROM pg_settings WHERE name = 'shared_buffers');
    RAISE NOTICE 'effective_cache_size: % MB', (SELECT setting::int / 1024 FROM pg_settings WHERE name = 'effective_cache_size');
    RAISE NOTICE 'work_mem: % MB', (SELECT setting::int / 1024 FROM pg_settings WHERE name = 'work_mem');
    RAISE NOTICE 'maintenance_work_mem: % MB', (SELECT setting::int / 1024 FROM pg_settings WHERE name = 'maintenance_work_mem');
    RAISE NOTICE 'checkpoint_completion_target: %', (SELECT setting FROM pg_settings WHERE name = 'checkpoint_completion_target');
    RAISE NOTICE 'wal_buffers: % MB', (SELECT setting::int / 1024 FROM pg_settings WHERE name = 'wal_buffers');
    RAISE NOTICE 'default_statistics_target: %', (SELECT setting FROM pg_settings WHERE name = 'default_statistics_target');
    RAISE NOTICE 'random_page_cost: %', (SELECT setting FROM pg_settings WHERE name = 'random_page_cost');
    RAISE NOTICE 'effective_io_concurrency: %', (SELECT setting FROM pg_settings WHERE name = 'effective_io_concurrency');
END $$;

-- ========================================
-- 8. 自动化维护任务
-- ========================================

-- 综合维护函数
CREATE OR REPLACE FUNCTION stock_data.daily_maintenance()
RETURNS TEXT AS $$
DECLARE
    maintenance_result TEXT := '';
BEGIN
    -- 1. 更新统计信息
    PERFORM stock_data.auto_update_statistics();
    maintenance_result := maintenance_result || '统计信息更新完成; ';

    -- 2. 清理旧数据
    DECLARE
        deleted_count INTEGER;
    BEGIN
        deleted_count := stock_data.cleanup_old_data('t_stock_daily', 3650);
        maintenance_result := maintenance_result || format('清理旧数据 %s 条; ', deleted_count);
    END;

    -- 3. 刷新物化视图
    PERFORM analytics.refresh_key_materialized_views();
    maintenance_result := maintenance_result || '物化视图刷新完成; ';

    -- 4. 重建索引（如果需要）
    -- REINDEX INDEX CONCURRENTLY stock_data.idx_stock_daily_symbol_date_range;

    -- 5. 更新分区
    PERFORM stock_data.create_monthly_partitions();
    maintenance_result := maintenance_result || '分区创建完成; ';

    -- 6. 缓存预热
    PERFORM stock_data.warmup_cache();
    maintenance_result := maintenance_result || '缓存预热完成; ';

    RETURN maintenance_result;
END;
$$ LANGUAGE plpgsql;

-- ========================================
-- 9. 性能监控视图
-- ========================================

-- 数据库性能概览
CREATE OR REPLACE VIEW analytics.v_database_performance_overview AS
SELECT
    'Database Size' as metric,
    pg_size_pretty(pg_database_size(current_database())) as value,
    'Total database size' as description
UNION ALL
SELECT
    'Cache Hit Ratio',
    ROUND((sum(blks_hit) - sum(blks_read)) * 100 / sum(blks_hit), 2) || '%',
    'Buffer cache hit ratio'
FROM pg_stat_database
WHERE datname = current_database()
UNION ALL
SELECT
    'Active Connections',
    COUNT(*),
    'Number of active connections'
FROM pg_stat_activity
WHERE state = 'active'
UNION ALL
SELECT
    'Slow Queries',
    COUNT(*),
    'Queries slower than 1 second'
FROM pg_stat_statements
WHERE mean_exec_time > 1000;

-- 表大小统计
CREATE OR REPLACE VIEW analytics.v_table_sizes AS
SELECT
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS total_size,
    pg_size_pretty(pg_relation_size(schemaname||'.'||tablename)) AS table_size,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename) - pg_relation_size(schemaname||'.'||tablename)) AS index_size,
    n_tup_ins as inserts,
    n_tup_upd as updates,
    n_tup_del as deletes,
    n_live_tup as live_tuples,
    n_dead_tup as dead_tuples
FROM pg_stat_user_tables
WHERE schemaname IN ('stock_data', 'analytics', 'audit')
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;

-- 创建定时任务（需要pg_cron扩展）
-- SELECT cron.schedule('daily-maintenance', '0 2 * * *', 'SELECT stock_data.daily_maintenance();');
-- SELECT cron.schedule('hourly-stats-update', '0 * * * *', 'SELECT stock_data.auto_update_statistics();');

COMMIT;

-- 输出优化完成信息
DO $$
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE '数据库性能优化脚本执行完成';
    RAISE NOTICE '优化项目:';
    RAISE NOTICE '  1. 高级索引策略 (复合索引、部分索引、表达式索引)';
    RAISE NOTICE '  2. 查询优化视图 (最新价格、价格变化、技术指标)';
    RAISE NOTICE '  3. 分区表管理 (自动创建、清理策略)';
    RAISE NOTICE '  4. 统计信息管理 (自动更新、优化策略)';
    RAISE NOTICE '  5. 查询性能分析 (慢查询监控、索引使用分析)';
    RAISE NOTICE '  6. 缓存优化 (物化视图刷新、缓存预热)';
    RAISE NOTICE '  7. 维护自动化 (日常维护任务)';
    RAISE NOTICE '  8. 性能监控视图 (数据库概览、表大小统计)';
    RAISE NOTICE '========================================';
END $$;