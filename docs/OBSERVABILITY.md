# LJWX Stock AI 2.0 - 可观测性与监控规范

## 监控架构概述

### 设计原则
- **全链路追踪**: 从请求到响应的完整链路监控
- **多维度指标**: 系统、业务、用户三层监控指标
- **实时告警**: 关键指标异常的及时通知
- **可视化分析**: 直观的仪表盘和趋势分析
- **根因分析**: 快速定位问题根本原因

### 监控技术栈
- **指标收集**: Prometheus + Custom Exporters
- **可视化**: Grafana + Custom Dashboards
- **日志聚合**: Structured Logging + JSON 格式
- **链路追踪**: LangGraph built-in tracing
- **告警通知**: AlertManager + Multi-channel notifications

## 核心监控指标体系

### 1. 系统级指标

#### 服务健康状态
```yaml
# service_health_metrics
- name: service_up
  type: gauge
  description: "服务是否正常运行"
  labels: [service_name, instance]

- name: service_last_success_timestamp
  type: gauge
  description: "服务最后成功响应时间"

- name: service_uptime
  type: counter
  description: "服务运行时间"
```

#### 性能指标
```yaml
# performance_metrics
- name: http_requests_total
  type: counter
  labels: [method, endpoint, status_code]
  description: "HTTP请求总数"

- name: http_request_duration_seconds
  type: histogram
  labels: [method, endpoint]
  buckets: [0.1, 0.5, 1.0, 2.0, 5.0, 10.0, 30.0]
  description: "HTTP请求响应时间分布"

- name: cpu_usage_percent
  type: gauge
  labels: [service, instance]
  description: "CPU使用率"

- name: memory_usage_bytes
  type: gauge
  labels: [service, instance, type]  # type: rss, cache, swap
  description: "内存使用量"

- name: disk_usage_percent
  type: gauge
  labels: [mount_point]
  description: "磁盘使用率"
```

### 2. 业务级指标

#### AI 推荐指标
```yaml
# ai_recommendation_metrics
- name: ai_recommendation_requests_total
  type: counter
  labels: [model_name, strategy, status]
  description: "AI推荐请求总数"

- name: ai_recommendation_duration_seconds
  type: histogram
  labels: [model_name, strategy]
  buckets: [1, 5, 10, 30, 60, 120, 300]
  description: "AI推荐处理时间"

- name: ai_recommendation_confidence_score
  type: histogram
  labels: [model_name, strategy]
  buckets: [0.1, 0.3, 0.5, 0.7, 0.9, 1.0]
  description: "AI推荐置信度分布"

- name: ai_recommendation_accuracy
  type: gauge
  labels: [model_name, strategy, timeframe]  # timeframe: 1d, 1w, 1m
  description: "AI推荐准确率"
```

#### 回测指标
```yaml
# backtest_metrics
- name: backtest_executions_total
  type: counter
  labels: [strategy, status]
  description: "回测执行总数"

- name: backtest_duration_seconds
  type: histogram
  labels: [strategy, symbols_count]
  buckets: [30, 60, 120, 300, 600, 1200, 1800]
  description: "回测执行时间"

- name: backtest_return_distribution
  type: histogram
  labels: [strategy, benchmark]
  buckets: [-0.5, -0.3, -0.2, -0.1, -0.05, 0, 0.05, 0.1, 0.2, 0.3, 0.5]
  description: "回测收益率分布"

- name: backtest_sharpe_ratio
  type: gauge
  labels: [strategy, period]
  description: "夏普比率"

- name: backtest_max_drawdown
  type: gauge
  labels: [strategy, period]
  description: "最大回撤"
```

#### 数据质量指标
```yaml
# data_quality_metrics
- name: data_collection_success_rate
  type: gauge
  labels: [data_source, data_type]
  description: "数据采集成功率"

- name: data_freshness_seconds
  type: gauge
  labels: [symbol, data_type]
  description: "数据新鲜度（秒）"

- name: data_completeness_ratio
  type: gauge
  labels: [symbol, date_range]
  description: "数据完整性比率"

- name: data_anomaly_count
  type: counter
  labels: [symbol, anomaly_type]
  description: "数据异常计数"
```

### 3. 流程编排指标

#### LangGraph 流程指标
```yaml
# flow_orchestration_metrics
- name: flow_executions_total
  type: counter
  labels: [flow_name, status]
  description: "流程执行总数"

- name: flow_duration_seconds
  type: histogram
  labels: [flow_name]
  buckets: [60, 300, 600, 1800, 3600, 7200]
  description: "流程执行时间"

- name: node_execution_duration_seconds
  type: histogram
  labels: [node_id, flow_name]
  buckets: [5, 10, 30, 60, 300, 600]
  description: "节点执行时间"

- name: flow_success_rate
  type: gauge
  labels: [flow_name]
  description: "流程成功率"

- name: active_flows_count
  type: gauge
  description: "当前活跃流程数"
```

## 服务 Exporter 配置

### 1. Data Collector Exporter
```python
# apps/data_collector/metrics.py
from prometheus_client import Counter, Histogram, Gauge, start_http_server
import time
import logging

logger = logging.getLogger(__name__)

# 数据采集指标
DATA_COLLECTION_REQUESTS = Counter(
    'data_collection_requests_total',
    'Total number of data collection requests',
    ['source', 'data_type', 'status']
)

DATA_COLLECTION_DURATION = Histogram(
    'data_collection_duration_seconds',
    'Time spent collecting data',
    ['source', 'data_type'],
    buckets=[5, 10, 30, 60, 120, 300, 600]
)

DATA_QUALITY_SCORE = Gauge(
    'data_quality_score',
    'Data quality score',
    ['symbol', 'data_type']
)

API_CREDENTIALS_USAGE = Counter(
    'api_credentials_usage_total',
    'API credentials usage',
    ['source', 'status']
)

class DataCollectorMetrics:
    def __init__(self):
        self.logger = logger

    def record_collection_start(self, source: str, data_type: str):
        """记录数据采集开始"""
        return DATA_COLLECTION_DURATION.labels(source=source, data_type=data_type).time()

    def record_collection_complete(self, source: str, data_type: str, status: str, duration_timer):
        """记录数据采集完成"""
        DATA_COLLECTION_REQUESTS.labels(
            source=source,
            data_type=data_type,
            status=status
        ).inc()
        duration_timer.observe_duration()

    def update_data_quality(self, symbol: str, data_type: str, score: float):
        """更新数据质量评分"""
        DATA_QUALITY_SCORE.labels(symbol=symbol, data_type=data_type).set(score)

    def record_api_usage(self, source: str, status: str):
        """记录API使用情况"""
        API_CREDENTIALS_USAGE.labels(source=source, status=status).inc()

# 启动 metrics 服务器
def start_metrics_server(port: int = 9101):
    """启动 Prometheus metrics 服务器"""
    try:
        start_http_server(port)
        logger.info(f"Metrics server started on port {port}")
    except Exception as e:
        logger.error(f"Failed to start metrics server: {e}")
```

### 2. AI Recommender Exporter
```python
# apps/ai_recommender/metrics.py
from prometheus_client import Counter, Histogram, Gauge

# AI 推荐指标
RECOMMENDATION_REQUESTS = Counter(
    'ai_recommendation_requests_total',
    'Total AI recommendation requests',
    ['model_name', 'strategy', 'status']
)

RECOMMENDATION_DURATION = Histogram(
    'ai_recommendation_duration_seconds',
    'Time spent generating recommendations',
    ['model_name', 'strategy'],
    buckets=[1, 5, 10, 30, 60, 120, 300]
)

RECOMMENDATION_CONFIDENCE = Histogram(
    'ai_recommendation_confidence_score',
    'AI recommendation confidence scores',
    ['model_name', 'strategy'],
    buckets=[0.1, 0.3, 0.5, 0.7, 0.9, 1.0]
)

MODEL_INFERENCE_TIME = Histogram(
    'model_inference_duration_seconds',
    'Model inference time',
    ['model_name'],
    buckets=[0.1, 0.5, 1.0, 2.0, 5.0, 10.0]
)

class AIRecommenderMetrics:
    def record_recommendation_start(self, model_name: str, strategy: str):
        """记录推荐开始"""
        return RECOMMENDATION_DURATION.labels(model_name=model_name, strategy=strategy).time()

    def record_recommendation_complete(self, model_name: str, strategy: str,
                                    status: str, duration_timer, confidence: float):
        """记录推荐完成"""
        RECOMMENDATION_REQUESTS.labels(
            model_name=model_name,
            strategy=strategy,
            status=status
        ).inc()

        if confidence is not None:
            RECOMMENDATION_CONFIDENCE.labels(
                model_name=model_name,
                strategy=strategy
            ).observe(confidence)

        duration_timer.observe_duration()

    def record_inference_time(self, model_name: str, duration: float):
        """记录模型推理时间"""
        MODEL_INFERENCE_TIME.labels(model_name=model_name).observe(duration)
```

### 3. Backtest Engine Exporter
```python
# apps/backtest_engine/metrics.py
from prometheus_client import Counter, Histogram, Gauge

# 回测指标
BACKTEST_EXECUTIONS = Counter(
    'backtest_executions_total',
    'Total backtest executions',
    ['strategy', 'status']
)

BACKTEST_DURATION = Histogram(
    'backtest_duration_seconds',
    'Backtest execution duration',
    ['strategy', 'symbols_count'],
    buckets=[30, 60, 120, 300, 600, 1200, 1800]
)

BACKTEST_PERFORMANCE = Gauge(
    'backtest_performance_metrics',
    'Backtest performance metrics',
    ['strategy', 'metric_type']  # metric_type: return, sharpe, max_drawdown
)

RISK_METRICS = Gauge(
    'backtest_risk_metrics',
    'Backtest risk metrics',
    ['strategy', 'risk_type']  # risk_type: volatility, var, cvar
)

class BacktestEngineMetrics:
    def record_backtest_start(self, strategy: str, symbols_count: int):
        """记录回测开始"""
        return BACKTEST_DURATION.labels(strategy=strategy, symbols_count=str(symbols_count)).time()

    def record_backtest_complete(self, strategy: str, status: str,
                               duration_timer, metrics: dict):
        """记录回测完成"""
        BACKTEST_EXECUTIONS.labels(strategy=strategy, status=status).inc()
        duration_timer.observe_duration()

        # 记录性能指标
        if 'total_return' in metrics:
            BACKTEST_PERFORMANCE.labels(
                strategy=strategy,
                metric_type='return'
            ).set(metrics['total_return'])

        if 'sharpe_ratio' in metrics:
            BACKTEST_PERFORMANCE.labels(
                strategy=strategy,
                metric_type='sharpe'
            ).set(metrics['sharpe_ratio'])

        if 'max_drawdown' in metrics:
            BACKTEST_PERFORMANCE.labels(
                strategy=strategy,
                metric_type='max_drawdown'
            ).set(metrics['max_drawdown'])

        # 记录风险指标
        if 'volatility' in metrics:
            RISK_METRICS.labels(
                strategy=strategy,
                risk_type='volatility'
            ).set(metrics['volatility'])
```

## Prometheus 配置

### 主配置文件
```yaml
# observability/prometheus/prometheus.yml
global:
  scrape_interval: 15s
  evaluation_interval: 15s
  external_labels:
    cluster: 'stock-ai-prod'
    replica: 'prometheus-1'

rule_files:
  - "alert_rules.yml"

alerting:
  alertmanagers:
    - static_configs:
        - targets:
          - alertmanager:9093

scrape_configs:
  # Prometheus 自监控
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  # 系统监控
  - job_name: 'node-exporter'
    static_configs:
      - targets: ['node-exporter:9100']

  # 数据采集服务
  - job_name: 'data-collector'
    static_configs:
      - targets: ['data-collector:9101']
    metrics_path: '/metrics'
    scrape_interval: 30s
    scrape_timeout: 10s

  # AI 推荐服务
  - job_name: 'ai-recommender'
    static_configs:
      - targets: ['ai-recommender:9102']
    metrics_path: '/metrics'
    scrape_interval: 30s

  # 回测引擎
  - job_name: 'backtest-engine'
    static_configs:
      - targets: ['backtest-engine:9103']
    metrics_path: '/metrics'
    scrape_interval: 30s

  # 报告服务
  - job_name: 'report-service'
    static_configs:
      - targets: ['report-service:9104']
    metrics_path: '/metrics'
    scrape_interval: 30s

  # 网关服务
  - job_name: 'gateway'
    static_configs:
      - targets: ['gateway:9100']
    metrics_path: '/metrics'
    scrape_interval: 15s

  # PostgreSQL Exporter
  - job_name: 'postgres-exporter'
    static_configs:
      - targets: ['postgres-exporter:9187']

  # Docker 监控
  - job_name: 'cadvisor'
    static_configs:
      - targets: ['cadvisor:8080']

  # LangGraph 监控
  - job_name: 'langgraph'
    static_configs:
      - targets: ['langgraph:8080']
    metrics_path: '/metrics'
    scrape_interval: 15s
```

### 告警规则配置
```yaml
# observability/prometheus/alert_rules.yml
groups:
  - name: stock_ai_alerts
    rules:
      # 服务可用性告警
      - alert: ServiceDown
        expr: up == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Service {{ $labels.instance }} is down"
          description: "Service {{ $labels.instance }} has been down for more than 1 minute."

      # 高错误率告警
      - alert: HighErrorRate
        expr: rate(http_requests_total{status_code=~"5.."}[5m]) > 0.1
        for: 2m
        labels:
          severity: warning
        annotations:
          summary: "High error rate detected"
          description: "Error rate is {{ $value | humanizePercentage }} on {{ $labels.instance }}."

      # 响应时间告警
      - alert: HighResponseTime
        expr: histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m])) > 5
        for: 3m
        labels:
          severity: warning
        annotations:
          summary: "High response time detected"
          description: "95th percentile response time is {{ $value }}s on {{ $labels.instance }}."

      # AI 推荐失败率告警
      - alert: AIRecommendationHighFailureRate
        expr: rate(ai_recommendation_requests_total{status="failed"}[5m]) /
              rate(ai_recommendation_requests_total[5m]) > 0.2
        for: 2m
        labels:
          severity: warning
        annotations:
          summary: "AI recommendation failure rate is high"
          description: "AI recommendation failure rate is {{ $value | humanizePercentage }}."

      # 回测执行超时告警
      - alert: BacktestExecutionTimeout
        expr: histogram_quantile(0.95, rate(backtest_duration_seconds_bucket[10m])) > 1800
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Backtest execution timeout"
          description: "95th percentile backtest execution time is {{ $value }}s."

      # 数据质量下降告警
      - alert: DataQualityDegradation
        expr: avg(data_quality_score) < 0.8
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Data quality degraded"
          description: "Average data quality score is {{ $value }}."

      # 流程执行失败率告警
      - alert: FlowExecutionHighFailureRate
        expr: rate(flow_executions_total{status="failed"}[5m]) /
              rate(flow_executions_total[5m]) > 0.15
        for: 3m
        labels:
          severity: warning
        annotations:
          summary: "Flow execution failure rate is high"
          description: "Flow execution failure rate is {{ $value | humanizePercentage }}."

      # 资源使用率告警
      - alert: HighCPUUsage
        expr: cpu_usage_percent > 80
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "High CPU usage"
          description: "CPU usage is {{ $value }}% on {{ $labels.instance }}."

      - alert: HighMemoryUsage
        expr: memory_usage_bytes / memory_total_bytes > 0.85
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "High memory usage"
          description: "Memory usage is {{ $value | humanizePercentage }} on {{ $labels.instance }}."

      - alert: DiskSpaceRunningOut
        expr: disk_usage_percent > 90
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Disk space running out"
          description: "Disk usage is {{ $value }}% on {{ $labels.mount_point }}."
```

## Grafana 仪表盘配置

### 1. 系统概览仪表盘
```json
{
  "dashboard": {
    "id": null,
    "title": "LJWX Stock AI - System Overview",
    "tags": ["stock-ai", "system"],
    "timezone": "browser",
    "panels": [
      {
        "id": 1,
        "title": "Service Status",
        "type": "stat",
        "targets": [
          {
            "expr": "up",
            "refId": "A"
          }
        ],
        "fieldConfig": {
          "defaults": {
            "mappings": [
              {
                "options": {
                  "0": {
                    "text": "DOWN",
                    "color": "red"
                  },
                  "1": {
                    "text": "UP",
                    "color": "green"
                  }
                },
                "type": "value"
              }
            ]
          }
        }
      },
      {
        "id": 2,
        "title": "Request Rate",
        "type": "graph",
        "targets": [
          {
            "expr": "rate(http_requests_total[5m])",
            "refId": "A"
          }
        ]
      },
      {
        "id": 3,
        "title": "Response Time",
        "type": "graph",
        "targets": [
          {
            "expr": "histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))",
            "refId": "A"
          }
        ]
      },
      {
        "id": 4,
        "title": "Error Rate",
        "type": "graph",
        "targets": [
          {
            "expr": "rate(http_requests_total{status_code=~\"5..\"}[5m]) / rate(http_requests_total[5m])",
            "refId": "A"
          }
        ]
      }
    ],
    "time": {
      "from": "now-1h",
      "to": "now"
    },
    "refresh": "5s"
  }
}
```

### 2. AI 推荐性能仪表盘
```json
{
  "dashboard": {
    "id": null,
    "title": "LJWX Stock AI - Recommendation Performance",
    "tags": ["stock-ai", "ai", "recommendations"],
    "panels": [
      {
        "id": 1,
        "title": "Recommendation Request Rate",
        "type": "graph",
        "targets": [
          {
            "expr": "rate(ai_recommendation_requests_total[5m])",
            "refId": "A"
          }
        ]
      },
      {
        "id": 2,
        "title": "Recommendation Success Rate",
        "type": "stat",
        "targets": [
          {
            "expr": "rate(ai_recommendation_requests_total{status=\"success\"}[5m]) / rate(ai_recommendation_requests_total[5m])",
            "refId": "A"
          }
        ]
      },
      {
        "id": 3,
        "title": "Recommendation Confidence Distribution",
        "type": "heatmap",
        "targets": [
          {
            "expr": "rate(ai_recommendation_confidence_score_bucket[5m])",
            "refId": "A"
          }
        ]
      },
      {
        "id": 4,
        "title": "Model Inference Time",
        "type": "graph",
        "targets": [
          {
            "expr": "histogram_quantile(0.95, rate(model_inference_duration_seconds_bucket[5m]))",
            "refId": "A"
          }
        ]
      }
    ]
  }
}
```

### 3. 业务指标仪表盘
```json
{
  "dashboard": {
    "id": null,
    "title": "LJWX Stock AI - Business Metrics",
    "tags": ["stock-ai", "business"],
    "panels": [
      {
        "id": 1,
        "title": "Daily Flow Executions",
        "type": "graph",
        "targets": [
          {
            "expr": "increase(flow_executions_total[1d])",
            "refId": "A"
          }
        ]
      },
      {
        "id": 2,
        "title": "Flow Success Rate",
        "type": "stat",
        "targets": [
          {
            "expr": "flow_success_rate",
            "refId": "A"
          }
        ]
      },
      {
        "id": 3,
        "title": "Backtest Return Distribution",
        "type": "histogram",
        "targets": [
          {
            "expr": "backtest_return_distribution",
            "refId": "A"
          }
        ]
      },
      {
        "id": 4,
        "title": "Average Sharpe Ratio by Strategy",
        "type": "graph",
        "targets": [
          {
            "expr": "avg(backtest_sharpe_ratio) by (strategy)",
            "refId": "A"
          }
        ]
      },
      {
        "id": 5,
        "title": "Data Quality Score",
        "type": "stat",
        "targets": [
          {
            "expr": "avg(data_quality_score)",
            "refId": "A"
          }
        ]
      }
    ]
  }
}
```

## 日志管理

### 结构化日志格式
```python
# common/logging_config.py
import json
import logging
from datetime import datetime
from typing import Dict, Any

class StructuredLogger:
    def __init__(self, name: str):
        self.logger = logging.getLogger(name)

    def log(self, level: str, message: str, **kwargs):
        """记录结构化日志"""
        log_entry = {
            "timestamp": datetime.utcnow().isoformat(),
            "level": level,
            "service": kwargs.get("service", self.logger.name),
            "message": message,
            "run_id": kwargs.get("run_id"),
            "trace_id": kwargs.get("trace_id"),
            "user_id": kwargs.get("user_id"),
            "request_id": kwargs.get("request_id"),
            "duration": kwargs.get("duration"),
            "status_code": kwargs.get("status_code"),
            "error": kwargs.get("error"),
            "extra": {k: v for k, v in kwargs.items()
                     if k not in ["service", "run_id", "trace_id", "user_id",
                                "request_id", "duration", "status_code", "error"]}
        }

        getattr(self.logger, level.lower())(json.dumps(log_entry))

# 使用示例
logger = StructuredLogger("data_collector")

def fetch_stock_data(symbols: list, run_id: str):
    start_time = time.time()
    try:
        # 执行数据采集逻辑
        data = fetch_data_impl(symbols)

        logger.log(
            level="INFO",
            message="Data collection completed successfully",
            run_id=run_id,
            symbols_count=len(symbols),
            duration=time.time() - start_time,
            status_code=200
        )

        return data

    except Exception as e:
        logger.log(
            level="ERROR",
            message="Data collection failed",
            run_id=run_id,
            error=str(e),
            duration=time.time() - start_time
        )
        raise
```

### 日志聚合配置 (可选: ELK Stack)
```yaml
# observability/docker-compose.monitoring.yml (扩展)
version: "3.9"
services:
  elasticsearch:
    image: docker.elastic.co/elasticsearch/elasticsearch:8.5.0
    environment:
      - discovery.type=single-node
      - xpack.security.enabled=false
    ports: ["9200:9200"]
    volumes:
      - elasticsearch_data:/usr/share/elasticsearch/data

  logstash:
    image: docker.elastic.co/logstash/logstash:8.5.0
    ports: ["5044:5044"]
    volumes:
      - ./logstash/pipeline:/usr/share/logstash/pipeline
    depends_on: [elasticsearch]

  kibana:
    image: docker.elastic.co/kibana/kibana:8.5.0
    ports: ["5601:5601"]
    environment:
      - ELASTICSEARCH_HOSTS=http://elasticsearch:9200
    depends_on: [elasticsearch]

volumes:
  elasticsearch_data:
```

## 告警通知配置

### AlertManager 配置
```yaml
# observability/alertmanager/alertmanager.yml
global:
  smtp_smarthost: 'smtp.gmail.com:587'
  smtp_from: 'alerts@stock-ai.com'
  smtp_auth_username: 'alerts@stock-ai.com'
  smtp_auth_password: 'your-app-password'

route:
  group_by: ['alertname']
  group_wait: 10s
  group_interval: 10s
  repeat_interval: 1h
  receiver: 'web.hook'
  routes:
    - match:
        severity: critical
      receiver: 'critical-alerts'
    - match:
        severity: warning
      receiver: 'warning-alerts'

receivers:
  - name: 'web.hook'
    webhook_configs:
      - url: 'http://localhost:5001/alerts'
        send_resolved: true

  - name: 'critical-alerts'
    email_configs:
      - to: 'oncall@stock-ai.com'
        subject: '[CRITICAL] Stock AI Alert: {{ .GroupLabels.alertname }}'
        body: |
          {{ range .Alerts }}
          Alert: {{ .Annotations.summary }}
          Description: {{ .Annotations.description }}
          Labels: {{ range .Labels.SortedPairs }}{{ .Name }}={{ .Value }} {{ end }}
          {{ end }}
    slack_configs:
      - api_url: 'YOUR_SLACK_WEBHOOK_URL'
        channel: '#alerts-critical'
        title: 'Critical Alert: {{ .GroupLabels.alertname }}'
        text: '{{ range .Alerts }}{{ .Annotations.description }}{{ end }}'

  - name: 'warning-alerts'
    email_configs:
      - to: 'dev-team@stock-ai.com'
        subject: '[WARNING] Stock AI Alert: {{ .GroupLabels.alertname }}'
    slack_configs:
      - api_url: 'YOUR_SLACK_WEBHOOK_URL'
        channel: '#alerts-warning'
        title: 'Warning Alert: {{ .GroupLabels.alertname }}'

inhibit_rules:
  - source_match:
      severity: 'critical'
    target_match:
      severity: 'warning'
    equal: ['alertname', 'instance']
```

## 部署与运维

### Docker Compose 扩展配置
```yaml
# infra/docker-compose.monitoring.yml (可单独文件或合并到主配置)
version: "3.9"
services:
  # Prometheus
  prometheus:
    image: prom/prometheus:latest
    ports:
      - "49090:9090"
    volumes:
      - ../observability/prometheus:/etc/prometheus
      - prometheus_data:/prometheus
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'
      - '--storage.tsdb.path=/prometheus'
      - '--web.console.libraries=/etc/prometheus/console_libraries'
      - '--web.console.templates=/etc/prometheus/consoles'
      - '--storage.tsdb.retention.time=30d'
      - '--web.enable-lifecycle'
    restart: unless-stopped

  # Grafana
  grafana:
    image: grafana/grafana:latest
    ports:
      - "43000:3000"
    volumes:
      - grafana_data:/var/lib/grafana
      - ../observability/grafana/provisioning:/etc/grafana/provisioning
      - ../observability/grafana/dashboards:/var/lib/grafana/dashboards
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin
      - GF_USERS_ALLOW_SIGN_UP=false
      - GF_INSTALL_PLUGINS=grafana-piechart-panel
    restart: unless-stopped
    depends_on: [prometheus]

  # AlertManager
  alertmanager:
    image: prom/alertmanager:latest
    ports:
      - "49093:9093"
    volumes:
      - ../observability/alertmanager:/etc/alertmanager
      - alertmanager_data:/alertmanager
    command:
      - '--config.file=/etc/alertmanager/alertmanager.yml'
      - '--storage.path=/alertmanager'
    restart: unless-stopped

  # Node Exporter
  node-exporter:
    image: prom/node-exporter:latest
    ports:
      - "49100:9100"
    volumes:
      - /proc:/host/proc:ro
      - /sys:/host/sys:ro
      - /:/rootfs:ro
    command:
      - '--path.procfs=/host/proc'
      - '--path.rootfs=/rootfs'
      - '--path.sysfs=/host/sys'
      - '--collector.filesystem.mount-points-exclude=^/(sys|proc|dev|host|etc)($$|/)'
    restart: unless-stopped

  # Cadvisor (容器监控)
  cadvisor:
    image: gcr.io/cadvisor/cadvisor:latest
    ports:
      - "48080:8080"
    volumes:
      - /:/rootfs:ro
      - /var/run:/var/run:rw
      - /sys:/sys:ro
      - /var/lib/docker:/var/lib/docker:ro
      - /dev/disk/:/dev/disk:ro
    privileged: true
    devices:
      - /dev/kmsg
    restart: unless-stopped

  # PostgreSQL Exporter
  postgres-exporter:
    image: prometheuscommunity/postgres-exporter:latest
    ports:
      - "49187:9187"
    environment:
      - DATA_SOURCE_NAME=postgresql://stock:stock123@postgres:5432/stock_ai?sslmode=disable
    restart: unless-stopped
    depends_on: [postgres]

volumes:
  prometheus_data:
  grafana_data:
  alertmanager_data:
```

### 监控启动脚本
```bash
#!/bin/bash
# scripts/start_monitoring.sh

echo "🚀 Starting monitoring stack..."

# 检查配置文件
if [ ! -f "observability/prometheus/prometheus.yml" ]; then
    echo "❌ Prometheus config not found"
    exit 1
fi

if [ ! -f "observability/grafana/provisioning/datasources/prometheus.yml" ]; then
    echo "❌ Grafana datasource config not found"
    exit 1
fi

# 启动监控服务
docker-compose -f infra/docker-compose.yml -f infra/docker-compose.monitoring.yml up -d

# 等待服务启动
echo "⏳ Waiting for services to start..."
sleep 30

# 检查服务健康状态
echo "🔍 Checking service health..."
curl -f http://localhost:49090/-/healthy || echo "❌ Prometheus not healthy"
curl -f http://localhost:43000/api/health || echo "❌ Grafana not healthy"

echo "✅ Monitoring stack started successfully!"
echo "📊 Grafana: http://localhost:43000 (admin/admin)"
echo "📈 Prometheus: http://localhost:49090"
echo "🚨 AlertManager: http://localhost:49093"
```

## 监控最佳实践

### 1. 指标命名规范
- 使用 snake_case 命名
- 包含单位和描述性后缀
- 使用有意义的标签
- 避免高基数标签

### 2. 告警策略
- **分层告警**: Critical -> Warning -> Info
- **避免告警风暴**: 使用分组和抑制
- **设置合理的持续时间**: 避免误报
- **多渠道通知**: Email + Slack + 短信

### 3. 性能优化
- **合理的采集间隔**: 平衡实时性和性能
- **使用预聚合**: 减少存储和查询开销
- **配置数据保留策略**: 控制存储成本
- **定期清理**: 删除过期的指标和告警

### 4. 可观测性文化
- **SRE 实践**: 错误预算、SLO/SLA
- **on-call 轮值**: 7x24 小时监控覆盖
- **事后分析**: 事件复盘和改进
- **持续优化**: 基于监控数据的系统改进

这套可观测性体系将为 LJWX Stock AI 2.0 提供全面的监控、告警和分析能力，确保系统的稳定运行和持续优化。