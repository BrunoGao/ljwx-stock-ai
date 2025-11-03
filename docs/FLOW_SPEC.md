# LJWX Stock AI 2.0 - 流程编排规范

## LangGraph 架构概述

### 编排设计原则
- **状态驱动**: 每个节点都有明确的输入输出状态
- **错误处理**: 完善的错误捕获和恢复机制
- **可观测性**: 每个节点都记录执行状态和指标
- **可复现性**: 相同输入产生相同输出
- **可扩展性**: 支持动态添加新节点和流程

### 核心组件
- **Flow**: 完整的业务流程定义
- **Node**: 流程中的执行单元
- **Context**: 节点间传递的数据上下文
- **State**: 流程执行状态
- **Triggers**: 流程触发器

## 主流程：Stock AI Full Cycle

### 流程图
```mermaid
graph TD
    A[Start] --> B[Prepare Parameters]
    B --> C[Data Validation]
    C --> D[Fetch Data]
    D --> E[Data Quality Check]
    E --> F[AI Recommend]
    F --> G[Backtest]
    G --> H[Risk Analysis]
    H --> I[Generate Report]
    I --> J[Audit & Archive]
    J --> K[End]

    D --> D1[Fetch Failed]
    D1 --> E1[Retry Logic]
    E1 --> D

    F --> F1[Recommend Failed]
    F1 --> F2[Fallback Strategy]
    F2 --> G

    G --> G1[Backtest Failed]
    G1 --> G2[Parameter Adjustment]
    G2 --> F
```

### YAML 配置文件
```yaml
# orchestration/langgraph/projects/stock_ai/flows/stock_ai_flow.yaml
flow:
  name: "Stock AI Full Cycle"
  version: "1.0.0"
  description: "完整的数据采集->AI推荐->回测->报告流程"
  project: "stock_ai"

  # 全局配置
  config:
    timeout: 3600  # 1小时超时
    retry_attempts: 3
    retry_delay: 5
    checkpoint_interval: 300
    notification_on_failure: true

  # 输入参数模式
  input_schema:
    type: "object"
    properties:
      symbols:
        type: "array"
        items:
          type: "string"
        minItems: 1
        maxItems: 100
      start_date:
        type: "string"
        format: "date"
      end_date:
        type: "string"
        format: "date"
      strategy:
        type: "string"
        enum: ["ai_topk", "equal_weight", "momentum", "mean_reversion"]
      k:
        type: "integer"
        minimum: 1
        maximum: 50
      initial_capital:
        type: "number"
        minimum: 100000
      rebalance:
        type: "string"
        enum: ["D", "W", "M", "Q"]
      benchmark:
        type: "string"
        default: "000300.SH"
    required: ["symbols", "start_date", "end_date", "strategy"]

  # 节点定义
  nodes:
    - id: "prepare_params"
      name: "参数预处理"
      type: "python"
      script: "scripts/prepare_params.py"
      timeout: 60
      retry_attempts: 2
      next: "validate_input"

    - id: "validate_input"
      name: "输入验证"
      type: "python"
      script: "scripts/validate_input.py"
      timeout: 30
      next: "fetch_data"
      on_error: "halt"

    - id: "fetch_data"
      name: "数据采集"
      type: "http"
      endpoint: "http://data_collector:45001/api/fetch/daily"
      method: "POST"
      headers:
        Content-Type: "application/json"
        X-Run-ID: "{{context.run_id}}"
      body_from: "prepare_params"
      timeout: 600
      retry_attempts: 3
      next: "check_data_quality"
      on_error: "fetch_retry"

    - id: "check_data_quality"
      name: "数据质量检查"
      type: "python"
      script: "scripts/check_data_quality.py"
      timeout: 120
      next: "ai_recommend"
      on_error: "data_fallback"

    - id: "ai_recommend"
      name: "AI 推荐"
      type: "http"
      endpoint: "http://ai_recommender:45002/api/recommend"
      method: "POST"
      body:
        run_id: "{{context.run_id}}"
        symbols: "{{context.symbols}}"
        strategy: "{{context.strategy}}"
        k: "{{context.k}}"
        features: ["technical", "fundamental", "sentiment", "sector"]
      timeout: 300
      retry_attempts: 2
      next: "backtest"
      on_error: "recommend_fallback"

    - id: "backtest"
      name: "回测执行"
      type: "http"
      endpoint: "http://backtest_engine:45003/api/backtest/run"
      method: "POST"
      body:
        run_id: "{{context.run_id}}"
        strategy: "ai_weighted"
        weights: "{{context.recommendations}}"
        start_date: "{{context.start_date}}"
        end_date: "{{context.end_date}}"
        initial_capital: "{{context.initial_capital}}"
        rebalance: "{{context.rebalance}}"
      timeout: 600
      retry_attempts: 2
      next: "risk_analysis"
      on_error: "backtest_retry"

    - id: "risk_analysis"
      name: "风险分析"
      type: "python"
      script: "scripts/risk_analysis.py"
      timeout: 180
      next: "generate_report"

    - id: "generate_report"
      name: "生成报告"
      type: "http"
      endpoint: "http://report_service:45004/api/report/generate"
      method: "POST"
      body:
        run_id: "{{context.run_id}}"
        report_type: "comprehensive"
        format: ["markdown", "pdf"]
      timeout: 300
      next: "audit_archive"

    - id: "audit_archive"
      name: "审计归档"
      type: "python"
      script: "scripts/audit_archive.py"
      timeout: 120
      next: "finalize"

    - id: "finalize"
      name: "完成"
      type: "python"
      script: "scripts/finalize.py"
      timeout: 60
      next: "done"

  # 错误处理流程
  error_handlers:
    - node: "fetch_data"
      error_type: "timeout"
      action: "retry"
      max_attempts: 3

    - node: "ai_recommend"
      error_type: "model_unavailable"
      action: "fallback"
      fallback_node: "recommend_fallback"

    - node: "backtest"
      error_type: "insufficient_data"
      action: "restart_from"
      restart_node: "fetch_data"

  # 输出定义
  output_schema:
    type: "object"
    properties:
      run_id:
        type: "string"
      status:
        type: "string"
        enum: ["success", "failed", "partial"]
      metrics:
        type: "object"
        properties:
          total_return:
            type: "number"
          sharpe_ratio:
            type: "number"
          max_drawdown:
            type: "number"
      report_urls:
        type: "object"
        properties:
          markdown:
            type: "string"
          pdf:
            type: "string"
      execution_summary:
        type: "object"
        properties:
          total_duration:
            type: "number"
          node_count:
            type: "integer"
          success_count:
            type: "integer"
```

## 核心节点脚本

### 1. 参数预处理 (prepare_params.py)
```python
# orchestration/langgraph/projects/stock_ai/scripts/prepare_params.py
import json
import logging
from datetime import datetime
from typing import Dict, Any

logger = logging.getLogger(__name__)

def prepare_params(context: Dict[str, Any]) -> Dict[str, Any]:
    """
    预处理输入参数，生成 run_id 和标准化的参数
    """
    try:
        # 生成唯一的 run_id
        timestamp = datetime.utcnow().isoformat()
        run_id = f"{timestamp}-stockai-{context.get('request_id', 'unknown')[:8]}"

        # 标准化参数
        symbols = context.get('symbols', [])
        strategy = context.get('strategy', 'ai_topk')
        k = context.get('k', 10)

        # 参数验证和默认值
        if not symbols:
            raise ValueError("Symbols list cannot be empty")

        if k > len(symbols):
            k = len(symbols)

        # 构建标准化的参数
        prepared_params = {
            'run_id': run_id,
            'symbols': symbols,
            'start_date': context.get('start_date'),
            'end_date': context.get('end_date'),
            'strategy': strategy,
            'k': k,
            'initial_capital': context.get('initial_capital', 1000000),
            'rebalance': context.get('rebalance', 'M'),
            'benchmark': context.get('benchmark', '000300.SH'),
            'request_time': timestamp,
            'request_source': context.get('request_source', 'api')
        }

        logger.info(f"Prepared parameters for run_id: {run_id}")
        return prepared_params

    except Exception as e:
        logger.error(f"Parameter preparation failed: {str(e)}")
        raise

def main():
    """LangGraph 入口函数"""
    import sys
    context = json.loads(sys.stdin.read())
    result = prepare_params(context)
    print(json.dumps(result))

if __name__ == "__main__":
    main()
```

### 2. 数据质量检查 (check_data_quality.py)
```python
# orchestration/langgraph/projects/stock_ai/scripts/check_data_quality.py
import json
import logging
from typing import Dict, Any, List
from datetime import datetime, timedelta

logger = logging.getLogger(__name__)

def check_data_quality(context: Dict[str, Any]) -> Dict[str, Any]:
    """
    检查采集到的数据质量
    """
    try:
        symbols = context.get('symbols', [])
        start_date = datetime.fromisoformat(context.get('start_date'))
        end_date = datetime.fromisoformat(context.get('end_date'))
        expected_days = (end_date - start_date).days + 1

        quality_report = {
            'run_id': context.get('run_id'),
            'quality_score': 0.0,
            'issues': [],
            'recommendations': [],
            'can_proceed': False
        }

        total_score = 0
        max_score = 0

        # 检查每个股票的数据完整性
        for symbol in symbols:
            symbol_data = context.get('data', {}).get(symbol, {})
            actual_days = len(symbol_data.get('daily_data', []))

            # 数据完整性评分
            completeness_score = min(actual_days / expected_days, 1.0)
            total_score += completeness_score
            max_score += 1

            if completeness_score < 0.8:
                quality_report['issues'].append(
                    f"{symbol}: 数据完整性不足 ({completeness_score:.1%})"
                )

            # 检查数据异常值
            daily_data = symbol_data.get('daily_data', [])
            if daily_data:
                # 检查价格异常
                prices = [d['close'] for d in daily_data if d.get('close')]
                if prices:
                    price_change = max(prices) / min(prices)
                    if price_change > 10:  # 10倍涨幅可能是数据错误
                        quality_report['issues'].append(
                            f"{symbol}: 价格数据异常 (最大涨幅 {price_change:.1f}倍)"
                        )

        # 计算总体质量评分
        quality_report['quality_score'] = total_score / max_score if max_score > 0 else 0

        # 决定是否可以继续
        quality_report['can_proceed'] = (
            quality_report['quality_score'] >= 0.7 and
            len([i for i in quality_report['issues'] if '异常' in i]) == 0
        )

        # 生成改进建议
        if not quality_report['can_proceed']:
            quality_report['recommendations'].extend([
                "重新采集缺失数据",
                "调整股票池范围",
                "延长数据采集时间范围"
            ])

        logger.info(f"Data quality check completed: {quality_report['quality_score']:.1%}")
        return {
            **context,
            'data_quality': quality_report
        }

    except Exception as e:
        logger.error(f"Data quality check failed: {str(e)}")
        raise

def main():
    import sys
    context = json.loads(sys.stdin.read())
    result = check_data_quality(context)
    print(json.dumps(result))

if __name__ == "__main__":
    main()
```

### 3. 风险分析 (risk_analysis.py)
```python
# orchestration/langgraph/projects/stock_ai/scripts/risk_analysis.py
import json
import logging
import numpy as np
from typing import Dict, Any

logger = logging.getLogger(__name__)

def calculate_risk_metrics(context: Dict[str, Any]) -> Dict[str, Any]:
    """
    计算风险指标
    """
    try:
        backtest_result = context.get('backtest_result', {})
        returns = backtest_result.get('returns', [])

        if not returns:
            return {
                'risk_metrics': {},
                'risk_level': 'unknown'
            }

        returns_array = np.array(returns)

        # 计算风险指标
        metrics = {
            'volatility': np.std(returns_array) * np.sqrt(252),  # 年化波动率
            'var_95': np.percentile(returns_array, 5),  # 95% VaR
            'cvar_95': np.mean(returns_array[returns_array <= np.percentile(returns_array, 5)]),  # 95% CVaR
            'skewness': float(calculate_skewness(returns_array)),
            'kurtosis': float(calculate_kurtosis(returns_array)),
            'max_consecutive_losses': calculate_max_consecutive_losses(returns_array),
            'calmar_ratio': calculate_calmar_ratio(returns_array, backtest_result.get('max_drawdown', 0))
        }

        # 风险等级评估
        risk_score = 0
        if metrics['volatility'] > 0.3:
            risk_score += 1
        if metrics['var_95'] < -0.05:
            risk_score += 1
        if metrics['max_consecutive_losses'] > 10:
            risk_score += 1

        risk_levels = ['low', 'medium', 'high']
        risk_level = risk_levels[min(risk_score, 2)]

        logger.info(f"Risk analysis completed: {risk_level} risk level")
        return {
            **context,
            'risk_metrics': metrics,
            'risk_level': risk_level
        }

    except Exception as e:
        logger.error(f"Risk analysis failed: {str(e)}")
        raise

def calculate_skewness(returns):
    """计算偏度"""
    mean = np.mean(returns)
    std = np.std(returns)
    return np.mean(((returns - mean) / std) ** 3)

def calculate_kurtosis(returns):
    """计算峰度"""
    mean = np.mean(returns)
    std = np.std(returns)
    return np.mean(((returns - mean) / std) ** 4) - 3

def calculate_max_consecutive_losses(returns):
    """计算最大连续亏损天数"""
    max_consecutive = 0
    current_consecutive = 0

    for ret in returns:
        if ret < 0:
            current_consecutive += 1
            max_consecutive = max(max_consecutive, current_consecutive)
        else:
            current_consecutive = 0

    return max_consecutive

def calculate_calmar_ratio(returns, max_drawdown):
    """计算卡尔玛比率"""
    total_return = np.prod(1 + np.array(returns)) - 1
    return total_return / abs(max_drawdown) if max_drawdown != 0 else 0

def main():
    import sys
    context = json.loads(sys.stdin.read())
    result = calculate_risk_metrics(context)
    print(json.dumps(result))

if __name__ == "__main__":
    main()
```

### 4. 审计归档 (audit_archive.py)
```python
# orchestration/langgraph/projects/stock_ai/scripts/audit_archive.py
import json
import logging
import hashlib
from datetime import datetime
from typing import Dict, Any

logger = logging.getLogger(__name__)

def create_audit_record(context: Dict[str, Any]) -> Dict[str, Any]:
    """
    创建审计记录
    """
    try:
        run_id = context.get('run_id')

        # 收集所有相关数据
        audit_data = {
            'run_id': run_id,
            'flow_name': 'stock_ai_flow',
            'project_name': 'stock_ai',
            'start_time': context.get('start_time'),
            'end_time': datetime.utcnow().isoformat(),
            'total_duration': 0,  # 需要计算
            'status': 'completed',
            'input_params': {
                'symbols': context.get('symbols'),
                'start_date': context.get('start_date'),
                'end_date': context.get('end_date'),
                'strategy': context.get('strategy'),
                'k': context.get('k'),
                'initial_capital': context.get('initial_capital'),
                'rebalance': context.get('rebalance')
            },
            'execution_summary': {
                'node_count': len(context.get('node_history', [])),
                'success_count': len([n for n in context.get('node_history', []) if n.get('status') == 'success']),
                'failed_count': len([n for n in context.get('node_history', []) if n.get('status') == 'failed'])
            },
            'results': {
                'ai_recommendations': context.get('recommendations', []),
                'backtest_metrics': context.get('backtest_result', {}).get('metrics', {}),
                'risk_metrics': context.get('risk_metrics', {}),
                'report_urls': context.get('report_urls', {})
            },
            'data_version': {
                'data_snapshot_uri': f"s3://stock-ai-snapshots/{run_id}/",
                'code_hash': calculate_code_hash(),
                'model_versions': {
                    'ai_recommender': context.get('model_version', 'unknown'),
                    'backtest_engine': 'v1.0.0'
                }
            }
        }

        # 计算总执行时间
        if audit_data['start_time']:
            start = datetime.fromisoformat(audit_data['start_time'])
            end = datetime.fromisoformat(audit_data['end_time'])
            audit_data['total_duration'] = (end - start).total_seconds()

        # 生成数据指纹
        audit_data['data_fingerprint'] = generate_data_fingerprint(audit_data)

        logger.info(f"Audit record created for run_id: {run_id}")
        return {
            **context,
            'audit_record': audit_data
        }

    except Exception as e:
        logger.error(f"Audit creation failed: {str(e)}")
        raise

def calculate_code_hash():
    """计算代码版本哈希"""
    try:
        import subprocess
        result = subprocess.run(['git', 'rev-parse', 'HEAD'],
                              capture_output=True, text=True)
        return result.stdout.strip() if result.returncode == 0 else 'unknown'
    except:
        return 'unknown'

def generate_data_fingerprint(audit_data):
    """生成数据指纹"""
    fingerprint_data = {
        'run_id': audit_data['run_id'],
        'input_params': audit_data['input_params'],
        'results_metrics': audit_data['results'].get('backtest_metrics', {})
    }
    fingerprint_str = json.dumps(fingerprint_data, sort_keys=True)
    return hashlib.sha256(fingerprint_str.encode()).hexdigest()[:16]

def main():
    import sys
    context = json.loads(sys.stdin.read())
    result = create_audit_record(context)
    print(json.dumps(result))

if __name__ == "__main__":
    main()
```

## 触发器配置

### 1. 定时触发器
```yaml
# orchestration/langgraph/projects/stock_ai/triggers/schedule.yaml
schedules:
  - name: "daily_market_close"
    cron: "0 16 * * 1-5"  # 工作日16:00
    flow: "stock_ai_flow"
    params:
      symbols: ["000300.SH"]  # 沪深300成分股
      start_date: "{{yesterday}}"
      end_date: "{{today}}"
      strategy: "ai_topk"
      k: 20
      initial_capital: 1000000
      rebalance: "M"

  - name: "weekly_portfolio_update"
    cron: "0 9 * * 1"  # 每周一9:00
    flow: "stock_ai_flow"
    params:
      symbols: "{{custom_stock_universe}}"
      start_date: "{{last_month}}"
      end_date: "{{yesterday}}"
      strategy: "momentum"
      k: 15
```

### 2. 事件触发器
```yaml
# orchestration/langgraph/projects/stock_ai/triggers/events.yaml
events:
  - name: "major_announcement"
    source: "data_collector"
    event_type: "major_announcement"
    filter:
      importance_level: ">= 4"
    flow: "stock_ai_flow"
    params:
      symbols: "{{event.symbols}}"
      start_date: "{{last_week}}"
      end_date: "{{today}}"
      strategy: "ai_topk"
      k: 10

  - name: "market_volatility_spike"
    source: "market_monitor"
    event_type: "volatility_spike"
    filter:
      vix_change: "> 20%"
    flow: "stock_ai_flow"
    params:
      strategy: "mean_reversion"
      rebalance: "W"
```

## 监控与告警

### 1. 流程监控指标
```yaml
# orchestration/langgraph/projects/stock_ai/monitoring/metrics.yaml
metrics:
  flow_metrics:
    - name: "flow_duration_seconds"
      type: "histogram"
      labels: ["flow_name", "status"]

    - name: "flow_success_rate"
      type: "gauge"
      labels: ["flow_name"]

    - name: "node_duration_seconds"
      type: "histogram"
      labels: ["node_id", "flow_name"]

    - name: "active_flows_count"
      type: "gauge"

  business_metrics:
    - name: "recommendation_accuracy"
      type: "gauge"
      labels: ["strategy", "timeframe"]

    - name: "backtest_return_distribution"
      type: "histogram"
      buckets: [-0.2, -0.1, -0.05, 0, 0.05, 0.1, 0.2]
```

### 2. 告警规则
```yaml
# orchestration/langgraph/projects/stock_ai/monitoring/alerts.yaml
alerts:
  - name: "FlowFailureRate"
    condition: "flow_success_rate < 0.9"
    duration: "5m"
    severity: "critical"
    annotations:
      summary: "流程成功率过低"
      description: "过去5分钟内流程成功率低于90%"

  - name: "NodeTimeout"
    condition: "node_duration_seconds > 1800"
    duration: "1s"
    severity: "warning"
    annotations:
      summary: "节点执行超时"
      description: "节点 {{ $labels.node_id }} 执行时间超过30分钟"

  - name: "DataQualityDrop"
    condition: "data_quality_score < 0.7"
    duration: "1m"
    severity: "warning"
    annotations:
      summary: "数据质量下降"
      description: "数据质量评分低于70%，可能影响AI推荐准确性"
```

## 部署与运行

### 1. 本地开发
```bash
# 启动 LangGraph 服务
docker run -d \
  --name langgraph \
  -p 48080:8080 \
  -v $(pwd)/orchestration/langgraph:/workspace \
  langgraph/langgraph:latest

# 运行流程
curl -X POST http://localhost:48080/api/flows/stock_ai_flow/run \
  -H "Content-Type: application/json" \
  -d '{
    "symbols": ["600519.SZ", "000858.SZ"],
    "start_date": "2023-01-01",
    "end_date": "2023-12-31",
    "strategy": "ai_topk",
    "k": 10,
    "initial_capital": 1000000,
    "rebalance": "M"
  }'
```

### 2. 生产部署
```yaml
# infra/langgraph-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: langgraph-server
spec:
  replicas: 2
  selector:
    matchLabels:
      app: langgraph-server
  template:
    metadata:
      labels:
        app: langgraph-server
    spec:
      containers:
      - name: langgraph
        image: langgraph/langgraph:latest
        ports:
        - containerPort: 8080
        volumeMounts:
        - name: projects
          mountPath: /workspace
        env:
        - name: LANGGRAPH_SECRET_KEY
          valueFrom:
            secretKeyRef:
              name: langgraph-secrets
              key: secret-key
      volumes:
      - name: projects
        persistentVolumeClaim:
          claimName: langgraph-projects
```

## 版本管理

### 流程版本控制
- **语义化版本**: 主版本.次版本.修订版本
- **向后兼容**: 保证同一主版本内的兼容性
- **版本标签**: 支持给流程打标签以便回滚

### 配置管理
- **环境隔离**: 开发、测试、生产环境独立配置
- **密钥管理**: 敏感信息使用外部密钥管理系统
- **配置验证**: 启动前验证配置完整性和正确性

## 性能优化

### 并行执行
```yaml
# 支持并行节点的配置
nodes:
  - id: "parallel_fetch"
    name: "并行数据采集"
    type: "parallel"
    nodes:
      - id: "fetch_daily"
        type: "http"
        endpoint: "http://data_collector:45001/api/fetch/daily"
      - id: "fetch_financial"
        type: "http"
        endpoint: "http://data_collector:45001/api/fetch/financial"
      - id: "fetch_news"
        type: "http"
        endpoint: "http://data_collector:45001/api/fetch/news"
    next: "data_aggregation"
```

### 缓存策略
- **节点级缓存**: 相同输入的节点结果缓存
- **数据缓存**: 采集的数据按时间窗口缓存
- **智能失效**: 基于数据更新时间的缓存失效策略