-- ========================================
-- Migration 001: 添加向量搜索支持
-- Version: 2.1.0
-- Date: 2025-11-03
-- Description: 添加pgvector扩展和向量索引支持
-- ========================================

\c stock_ai;

-- 安装pgvector扩展
CREATE EXTENSION IF NOT EXISTS vector;

-- 为新闻表添加向量列（如果不存在）
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                   WHERE table_name = 't_news_sentiment' AND column_name = 'title_embedding') THEN
        ALTER TABLE stock_data.t_news_sentiment
        ADD COLUMN title_embedding vector(768),
        ADD COLUMN content_embedding vector(768);
    END IF;
END $$;

-- 创建向量索引
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_news_title_embedding
ON stock_data.t_news_sentiment USING ivfflat (title_embedding vector_cosine_ops) WITH (lists = 100);

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_news_content_embedding
ON stock_data.t_news_sentiment USING ivfflat (content_embedding vector_cosine_ops) WITH (lists = 100);

-- 创建向量搜索函数
CREATE OR REPLACE FUNCTION stock_data.find_similar_news(
    p_embedding vector(768),
    p_limit INTEGER DEFAULT 10
) RETURNS TABLE (
    id BIGINT,
    title VARCHAR(500),
    content TEXT,
    similarity DECIMAL(3,2),
    pub_time TIMESTAMP,
    symbols VARCHAR(20)[]
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        ns.id,
        ns.title,
        ns.content,
        1 - (ns.title_embedding <=> p_embedding) as similarity,
        ns.pub_time,
        ns.symbols
    FROM stock_data.t_news_sentiment ns
    WHERE ns.title_embedding IS NOT NULL
    ORDER BY ns.title_embedding <=> p_embedding
    LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;

-- 创建新闻情感相似度分析函数
CREATE OR REPLACE FUNCTION stock_data.analyze_sentiment_similarity(
    p_symbol VARCHAR(20),
    p_days_back INTEGER DEFAULT 30
) RETURNS TABLE (
    date DATE,
    avg_sentiment DECIMAL(4,3),
    news_count BIGINT,
    sentiment_trend VARCHAR(10)
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        DATE(pub_time) as date,
        AVG(sentiment) as avg_sentiment,
        COUNT(*) as news_count,
        CASE
            WHEN AVG(sentiment) > 0.1 THEN 'POSITIVE'
            WHEN AVG(sentiment) < -0.1 THEN 'NEGATIVE'
            ELSE 'NEUTRAL'
        END as sentiment_trend
    FROM stock_data.t_news_sentiment
    WHERE symbols @> ARRAY[p_symbol]
    AND pub_time >= CURRENT_DATE - INTERVAL '%s days'
    GROUP BY DATE(pub_time)
    ORDER BY date DESC;
END;
$$ LANGUAGE plpgsql;

-- 创建推荐结果向量聚类分析函数
CREATE OR REPLACE FUNCTION analytics.cluster_recommendations_by_features(
    p_run_id VARCHAR(50),
    p_algorithm VARCHAR(20) DEFAULT 'kmeans'
) RETURNS TABLE (
    cluster_id INTEGER,
    avg_score DECIMAL(8,4),
    stock_count BIGINT,
    common_features JSONB
) AS $$
BEGIN
    -- 这里实现特征聚类逻辑
    -- 暂时返回基础统计信息
    RETURN QUERY
    SELECT
        1 as cluster_id,
        AVG(score) as avg_score,
        COUNT(*) as stock_count,
        jsonb_build_object('avg_weight', AVG(weight)) as common_features
    FROM stock_data.t_ai_recommend
    WHERE run_id = p_run_id
    GROUP BY FLOOR(score / 2); -- 简单的按分数分组
END;
$$ LANGUAGE plpgsql;

COMMIT;