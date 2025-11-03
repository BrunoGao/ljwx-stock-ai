-- ========================================
-- Migration 002: 添加实时监控支持
-- Version: 2.2.0
-- Date: 2025-11-03
-- Description: 添加实时数据监控和预警功能
-- ========================================

\c stock_ai;

-- 创建实时数据监控表
CREATE TABLE IF NOT EXISTS analytics.t_real_time_metrics (
    id BIGSERIAL PRIMARY KEY,
    metric_name VARCHAR(100) NOT NULL,
    metric_value DECIMAL(15,6) NOT NULL,
    metric_unit VARCHAR(20),
    tags JSONB,
    timestamp TIMESTAMPTZ NOT NULL DEFAULT now(),
    service_name VARCHAR(50),
    instance_id VARCHAR(50),

    -- 预警信息
    threshold_warning DECIMAL(15,6),
    threshold_critical DECIMAL(15,6),
    alert_level VARCHAR(20) CHECK (alert_level IN ('NORMAL', 'WARNING', 'CRITICAL')),

    created_at TIMESTAMP DEFAULT now()
);

-- 创建分区表（按天分区）
CREATE TABLE IF NOT EXISTS analytics.t_real_time_metrics_y2024m11 PARTITION OF analytics.t_real_time_metrics
FOR VALUES FROM ('2024-11-01') TO ('2024-12-01');

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_real_time_metrics_name_time ON analytics.t_real_time_metrics (metric_name, timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_real_time_metrics_service ON analytics.t_real_time_metrics (service_name, timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_real_time_metrics_alert ON analytics.t_real_time_metrics (alert_level, timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_real_time_metrics_tags ON analytics.t_real_time_metrics USING GIN (tags);

-- 创建数据订阅和通知表
CREATE TABLE IF NOT EXISTS analytics.t_alert_subscriptions (
    id BIGSERIAL PRIMARY KEY,
    subscription_name VARCHAR(100) NOT NULL,
    metric_name VARCHAR(100) NOT NULL,
    threshold_warning DECIMAL(15,6),
    threshold_critical DECIMAL(15,6),
    comparison_operator VARCHAR(10) DEFAULT 'gt', -- gt, lt, eq, gte, lte
    notification_channels TEXT[], -- ['email', 'slack', 'webhook']
    notification_recipients TEXT[],
    is_active BOOLEAN DEFAULT TRUE,
    cooldown_minutes INTEGER DEFAULT 15, -- 冷却时间（分钟）
    created_by VARCHAR(50),
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_alert_subscriptions_metric ON analytics.t_alert_subscriptions (metric_name);
CREATE INDEX IF NOT EXISTS idx_alert_subscriptions_active ON analytics.t_alert_subscriptions (is_active);

-- 创建告警历史表
CREATE TABLE IF NOT EXISTS analytics.t_alert_history (
    id BIGSERIAL PRIMARY KEY,
    subscription_id BIGINT REFERENCES analytics.t_alert_subscriptions(id),
    metric_name VARCHAR(100) NOT NULL,
    metric_value DECIMAL(15,6) NOT NULL,
    threshold_value DECIMAL(15,6),
    alert_level VARCHAR(20) NOT NULL,
    alert_message TEXT,
    notification_status VARCHAR(20) DEFAULT 'PENDING', -- PENDING, SENT, FAILED
    notification_details JSONB,
    triggered_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    resolved_at TIMESTAMPTZ,
    duration_minutes INTEGER
);

CREATE INDEX IF NOT EXISTS idx_alert_history_triggered ON analytics.t_alert_history (triggered_at DESC);
CREATE INDEX IF NOT EXISTS idx_alert_history_level ON analytics.t_alert_history (alert_level);
CREATE INDEX IF NOT EXISTS idx_alert_history_status ON analytics.t_alert_history (notification_status);

-- 创建系统性能监控表
CREATE TABLE IF NOT EXISTS analytics.t_system_performance (
    id BIGSERIAL PRIMARY KEY,
    instance_id VARCHAR(50) NOT NULL,
    service_name VARCHAR(50) NOT NULL,

    -- CPU指标
    cpu_usage_percent DECIMAL(5,2),
    cpu_load_1m DECIMAL(8,4),
    cpu_load_5m DECIMAL(8,4),
    cpu_load_15m DECIMAL(8,4),

    -- 内存指标
    memory_usage_bytes BIGINT,
    memory_available_bytes BIGINT,
    memory_usage_percent DECIMAL(5,2),

    -- 磁盘指标
    disk_usage_bytes BIGINT,
    disk_available_bytes BIGINT,
    disk_usage_percent DECIMAL(5,2),
    disk_io_read_bytes BIGINT,
    disk_io_write_bytes BIGINT,

    -- 网络指标
    network_bytes_sent BIGINT,
    network_bytes_received BIGINT,
    network_packets_sent BIGINT,
    network_packets_received BIGINT,

    -- 进程指标
    process_count INTEGER,
    process_cpu_usage DECIMAL(5,2),
    process_memory_usage BIGINT,

    timestamp TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_at TIMESTAMP DEFAULT now()
);

-- 创建分区表（按小时分区）
CREATE TABLE IF NOT EXISTS analytics.t_system_performance_y2024m11d01h00 PARTITION OF analytics.t_system_performance
FOR VALUES FROM ('2024-11-01 00:00:00') TO ('2024-11-01 01:00:00');

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_system_performance_instance_time ON analytics.t_system_performance (instance_id, timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_system_performance_service ON analytics.t_system_performance (service_name, timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_system_performance_cpu ON analytics.t_system_performance (cpu_usage_percent) WHERE cpu_usage_percent > 80;

-- 创建API性能监控表
CREATE TABLE IF NOT EXISTS analytics.t_api_performance (
    id BIGSERIAL PRIMARY KEY,
    request_id VARCHAR(100) UNIQUE NOT NULL,
    service_name VARCHAR(50) NOT NULL,
    endpoint VARCHAR(200) NOT NULL,
    method VARCHAR(10) NOT NULL,
    http_status INTEGER NOT NULL,
    request_size_bytes BIGINT,
    response_size_bytes BIGINT,

    -- 响应时间
    total_duration_ms INTEGER,
    connection_time_ms INTEGER,
    dns_time_ms INTEGER,
    ssl_time_ms INTEGER,
    processing_time_ms INTEGER,

    -- 错误信息
    error_code VARCHAR(50),
    error_message TEXT,

    -- 用户信息
    user_id VARCHAR(50),
    user_agent TEXT,
    client_ip INET,

    timestamp TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 创建分区表（按天分区）
CREATE TABLE IF NOT EXISTS analytics.t_api_performance_y2024m11 PARTITION OF analytics.t_api_performance
FOR VALUES FROM ('2024-11-01') TO ('2024-12-01');

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_api_performance_endpoint_time ON analytics.t_api_performance (endpoint, timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_api_performance_service ON analytics.t_api_performance (service_name, timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_api_performance_status ON analytics.t_api_performance (http_status);
CREATE INDEX IF NOT EXISTS idx_api_performance_duration ON analytics.t_api_performance (total_duration_ms);
CREATE INDEX IF NOT EXISTS idx_api_performance_slow ON analytics.t_api_performance (total_duration_ms) WHERE total_duration_ms > 5000;

-- 创建数据库性能监控表
CREATE TABLE IF NOT EXISTS analytics.t_database_performance (
    id BIGSERIAL PRIMARY KEY,
    metric_type VARCHAR(50) NOT NULL, -- query, connection, lock, cache
    metric_name VARCHAR(100) NOT NULL,
    metric_value DECIMAL(15,6) NOT NULL,

    -- 查询性能详情
    query_hash VARCHAR(64),
    query_text TEXT,
    execution_time_ms INTEGER,
    rows_returned BIGINT,
    rows_examined BIGINT,

    -- 连接信息
    active_connections INTEGER,
    idle_connections INTEGER,
    max_connections INTEGER,

    timestamp TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_database_performance_type_time ON analytics.t_database_performance (metric_type, timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_database_performance_query ON analytics.t_database_performance (query_hash, timestamp DESC) WHERE query_hash IS NOT NULL;

-- 创建实时监控函数
CREATE OR REPLACE FUNCTION analytics.insert_real_time_metric(
    p_metric_name VARCHAR(100),
    p_metric_value DECIMAL(15,6),
    p_service_name VARCHAR(50) DEFAULT NULL,
    p_tags JSONB DEFAULT NULL,
    p_timestamp TIMESTAMPTZ DEFAULT now()
) RETURNS VOID AS $$
BEGIN
    INSERT INTO analytics.t_real_time_metrics (
        metric_name, metric_value, service_name, tags, timestamp
    ) VALUES (
        p_metric_name, p_metric_value, p_service_name, p_tags, p_timestamp
    );

    -- 检查是否需要触发告警
    PERFORM analytics.check_alert_conditions(p_metric_name, p_metric_value, p_timestamp);
END;
$$ LANGUAGE plpgsql;

-- 创建告警检查函数
CREATE OR REPLACE FUNCTION analytics.check_alert_conditions(
    p_metric_name VARCHAR(100),
    p_metric_value DECIMAL(15,6),
    p_timestamp TIMESTAMPTZ
) RETURNS VOID AS $$
DECLARE
    subscription_record analytics.t_alert_subscriptions%ROWTYPE;
    alert_triggered BOOLEAN := FALSE;
    alert_level VARCHAR(20);
    threshold_value DECIMAL(15,6);
BEGIN
    FOR subscription_record IN
        SELECT * FROM analytics.t_alert_subscriptions
        WHERE metric_name = p_metric_name
        AND is_active = TRUE
    LOOP
        -- 检查告警条件
        CASE subscription_record.comparison_operator
            WHEN 'gt' THEN
                IF p_metric_value > subscription_record.threshold_critical THEN
                    alert_triggered := TRUE;
                    alert_level := 'CRITICAL';
                    threshold_value := subscription_record.threshold_critical;
                ELSIF p_metric_value > subscription_record.threshold_warning THEN
                    alert_triggered := TRUE;
                    alert_level := 'WARNING';
                    threshold_value := subscription_record.threshold_warning;
                END IF;
            WHEN 'lt' THEN
                IF p_metric_value < subscription_record.threshold_critical THEN
                    alert_triggered := TRUE;
                    alert_level := 'CRITICAL';
                    threshold_value := subscription_record.threshold_critical;
                ELSIF p_metric_value < subscription_record.threshold_warning THEN
                    alert_triggered := TRUE;
                    alert_level := 'WARNING';
                    threshold_value := subscription_record.threshold_warning;
                END IF;
            WHEN 'gte' THEN
                IF p_metric_value >= subscription_record.threshold_critical THEN
                    alert_triggered := TRUE;
                    alert_level := 'CRITICAL';
                    threshold_value := subscription_record.threshold_critical;
                ELSIF p_metric_value >= subscription_record.threshold_warning THEN
                    alert_triggered := TRUE;
                    alert_level := 'WARNING';
                    threshold_value := subscription_record.threshold_warning;
                END IF;
            WHEN 'lte' THEN
                IF p_metric_value <= subscription_record.threshold_critical THEN
                    alert_triggered := TRUE;
                    alert_level := 'CRITICAL';
                    threshold_value := subscription_record.threshold_critical;
                ELSIF p_metric_value <= subscription_record.threshold_warning THEN
                    alert_triggered := TRUE;
                    alert_level := 'WARNING';
                    threshold_value := subscription_record.threshold_warning;
                END IF;
        END CASE;

        -- 如果触发告警，记录到历史表
        IF alert_triggered THEN
            INSERT INTO analytics.t_alert_history (
                subscription_id, metric_name, metric_value, threshold_value,
                alert_level, triggered_at
            ) VALUES (
                subscription_record.id, p_metric_name, p_metric_value, threshold_value,
                alert_level, p_timestamp
            );
        END IF;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- 创建监控仪表盘视图
CREATE OR REPLACE VIEW analytics.v_real_time_dashboard AS
SELECT
    metric_name,
    AVG(metric_value) as avg_value,
    MAX(metric_value) as max_value,
    MIN(metric_value) as min_value,
    COUNT(*) as sample_count,
    MAX(timestamp) as latest_timestamp,
    CASE
        WHEN MAX(alert_level) = 'CRITICAL' THEN 'CRITICAL'
        WHEN MAX(alert_level) = 'WARNING' THEN 'WARNING'
        ELSE 'NORMAL'
    END as overall_status
FROM analytics.t_real_time_metrics
WHERE timestamp >= now() - INTERVAL '1 hour'
GROUP BY metric_name;

-- 创建系统健康状态视图
CREATE OR REPLACE VIEW analytics.v_system_health AS
SELECT
    sp.service_name,
    AVG(sp.cpu_usage_percent) as avg_cpu_usage,
    AVG(sp.memory_usage_percent) as avg_memory_usage,
    AVG(sp.disk_usage_percent) as avg_disk_usage,
    COUNT(*) as sample_count,
    MAX(sp.timestamp) as latest_timestamp,
    CASE
        WHEN AVG(sp.cpu_usage_percent) > 80 OR
             AVG(sp.memory_usage_percent) > 85 OR
             AVG(sp.disk_usage_percent) > 90 THEN 'UNHEALTHY'
        WHEN AVG(sp.cpu_usage_percent) > 60 OR
             AVG(sp.memory_usage_percent) > 70 OR
             AVG(sp.disk_usage_percent) > 75 THEN 'WARNING'
        ELSE 'HEALTHY'
    END as health_status
FROM analytics.t_system_performance sp
WHERE sp.timestamp >= now() - INTERVAL '5 minutes'
GROUP BY sp.service_name;

-- 创建API性能统计视图
CREATE OR REPLACE VIEW analytics.v_api_performance_summary AS
SELECT
    service_name,
    endpoint,
    method,
    COUNT(*) as request_count,
    AVG(total_duration_ms) as avg_duration_ms,
    MAX(total_duration_ms) as max_duration_ms,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY total_duration_ms) as p95_duration_ms,
    COUNT(CASE WHEN http_status >= 400 THEN 1 END) as error_count,
    ROUND(COUNT(CASE WHEN http_status >= 400 THEN 1 END) * 100.0 / COUNT(*), 2) as error_rate_percent,
    MAX(timestamp) as latest_request
FROM analytics.t_api_performance
WHERE timestamp >= now() - INTERVAL '1 hour'
GROUP BY service_name, endpoint, method;

-- 插入默认告警订阅
INSERT INTO analytics.t_alert_subscriptions (
    subscription_name, metric_name, threshold_warning, threshold_critical,
    comparison_operator, notification_channels
) VALUES
('CPU使用率告警', 'cpu_usage_percent', 80, 90, 'gt', ARRAY['email', 'slack']),
('内存使用率告警', 'memory_usage_percent', 85, 95, 'gt', ARRAY['email', 'slack']),
('磁盘使用率告警', 'disk_usage_percent', 80, 90, 'gt', ARRAY['email', 'slack']),
('API响应时间告警', 'api_response_time_ms', 5000, 10000, 'gt', ARRAY['email', 'slack']),
('API错误率告警', 'api_error_rate_percent', 5, 10, 'gt', ARRAY['email', 'slack'])
ON CONFLICT DO NOTHING;

-- 创建触发器：自动更新updated_at
CREATE TRIGGER alert_subscriptions_updated_at
    BEFORE UPDATE ON analytics.t_alert_subscriptions
    FOR EACH ROW
    EXECUTE FUNCTION stock_data.update_updated_at_column();

COMMIT;

-- 输出迁移完成信息
DO $$
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE '实时监控迁移完成 (Migration 002)';
    RAISE NOTICE '已创建表: 6个监控相关表';
    RAISE NOTICE '新增功能: 实时指标监控、告警系统、性能追踪';
    RAISE NOTICE '视图: 3个监控仪表盘视图';
    RAISE NOTICE '默认告警: 5个基础告警订阅';
    RAISE NOTICE '========================================';
END $$;