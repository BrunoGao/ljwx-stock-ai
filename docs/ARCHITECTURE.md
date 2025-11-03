# LJWX Stock AI 2.0 - 系统架构文档

## 架构总览

### 系统定位
LJWX Stock AI 2.0 是一个企业级的 AI 股票推荐与回测平台，采用现代化的微服务架构，实现从数据采集到智能推荐、回测验证、报告生成的全流程自动化。

### 核心价值主张
- **透明化**: 每个决策过程都可追踪、可解释
- **智能化**: 融合多维度数据和 AI 算法
- **可复现**: 数据、参数、代码版本化管理
- **可扩展**: 模块化设计支持灵活扩展

## 技术架构图

```mermaid
graph TB
    subgraph "用户层"
        UI[Web Dashboard]
        API[REST API]
        DifyUI[Dify Workflow UI]
    end

    subgraph "网关层"
        Gateway[API Gateway:45000]
    end

    subgraph "业务服务层"
        DC[Data Collector:45001]
        AI[AI Recommender:45002]
        BE[Backtest Engine:45003]
        RS[Report Service:45004]
        DA[Dashboard API:45005]
    end

    subgraph "编排层"
        LangGraph[LangGraph:48080]
        Flow[Stock AI Flow]
    end

    subgraph "数据层"
        PG[(PostgreSQL:5432)]
        Timescale[(TimescaleDB)]
        MinIO[(MinIO)]
        Parquet[Parquet Files]
    end

    subgraph "监控层"
        Prometheus[Prometheus:49090]
        Grafana[Grafana:43000]
        AlertManager[AlertManager:49093]
    end

    subgraph "外部数据源"
        Tushare[Tushare API]
        EastMoney[东方财富]
        Sina[新浪财经]
        CNInfo[巨潮资讯]
    end

    UI --> Gateway
    API --> Gateway
    DifyUI --> LangGraph

    Gateway --> DC
    Gateway --> AI
    Gateway --> BE
    Gateway --> RS
    Gateway --> DA

    LangGraph --> DC
    LangGraph --> AI
    LangGraph --> BE
    LangGraph --> RS

    DC --> PG
    AI --> PG
    BE --> PG
    RS --> MinIO
    DA --> PG

    DC --> Tushare
    DC --> EastMoney
    DC --> Sina
    DC --> CNInfo

    Prometheus --> DC
    Prometheus --> AI
    Prometheus --> BE
    Prometheus --> RS
    Prometheus --> Gateway

    Grafana --> Prometheus
    AlertManager --> Prometheus
```

## 分层架构详解

### 1. 接入层 (Access Layer)

#### API Gateway (端口 45000)
- **职责**: 统一入口、认证授权、路由转发、限流熔断
- **技术栈**: FastAPI + Nginx
- **关键功能**:
  - JWT 认证和 RBAC 权限控制
  - 请求路由和负载均衡
  - API 限流和熔断保护
  - 请求/响应日志记录
  - CORS 和安全防护

#### Web Dashboard
- **职责**: 用户界面、数据可视化、交互操作
- **技术栈**: Vue3 + ECharts + Element Plus
- **关键功能**:
  - 实时数据展示
  - 交互式图表
  - 参数配置界面
  - 报告查看和下载

### 2. 业务服务层 (Business Service Layer)

#### Data Collector (端口 45001)
- **职责**: 多源数据采集、清洗、标准化
- **技术栈**: Python + Requests + BeautifulSoup + SQLAlchemy
- **数据源**:
  - Tushare: 行情数据、财务数据
  - 东方财富: 板块数据、资金流向
  - 新浪财经: 新闻舆情
  - 巨潮资讯: 公司公告
- **关键功能**:
  - 增量数据采集
  - 数据质量检查
  - 异常数据检测
  - 双写机制 (PostgreSQL + Parquet)

#### AI Recommender (端口 45002)
- **职责**: 股票推荐、权重计算、风险评估
- **技术栈**: Python + Scikit-learn + XGBoost + Transformers
- **模型类型**:
  - 传统机器学习: XGBoost、RandomForest
  - 深度学习: LSTM、Transformer
  - 大语言模型: Qwen、DeepSeek
- **关键功能**:
  - 多因子特征工程
  - 模型集成推理
  - 推荐解释生成
  - 置信度评估

#### Backtest Engine (端口 45003)
- **职责**: 策略回测、风险评估、绩效分析
- **技术栈**: Python + Backtrader + NumPy + Pandas
- **关键功能**:
  - 多策略回测支持
  - 成本和滑点模拟
  - 风险指标计算
  - 基准比较分析
  - 参数优化

#### Report Service (端口 45004)
- **职责**: 报告生成、文档转换、文件管理
- **技术栈**: Python + Jinja2 + WeasyPrint + MinIO
- **关键功能**:
  - Markdown 报告生成
  - PDF 转换
  - 模板管理
  - 文件存储和版本控制

#### Dashboard API (端口 45005)
- **职责**: 数据聚合、图表数据准备、实时更新
- **技术栈**: FastAPI + Redis + WebSocket
- **关键功能**:
  - 实时数据推送
  - 聚合计算
  - 缓存管理
  - WebSocket 连接

### 3. 编排层 (Orchestration Layer)

#### LangGraph (端口 48080)
- **职责**: 流程编排、状态管理、错误处理
- **技术栈**: LangGraph + Docker
- **核心流程**:
  1. 参数准备和验证
  2. 数据采集和质量检查
  3. AI 推荐生成
  4. 回测执行
  5. 风险分析
  6. 报告生成
  7. 审计归档
- **关键特性**:
  - 可视化流程设计
  - 节点级监控
  - 错误重试机制
  - Checkpoint 支持

#### Dify Integration
- **职责**: 工作流界面、Prompt 管理、用户交互
- **技术栈**: Dify + LangChain
- **关键功能**:
  - 可视化工作流编辑
  - Prompt 模板管理
  - 模型配置
  - 结果展示

### 4. 数据层 (Data Layer)

#### PostgreSQL + TimescaleDB
- **职责**: 主数据库、时序数据存储
- **关键表**:
  - 行情数据: t_stock_daily, t_stock_minute
  - 财务数据: t_financial_report, t_financial_indicator
  - AI 结果: t_ai_recommend
  - 回测结果: t_backtest_result
  - 追踪审计: t_run_trace, t_run_audit
- **特性**:
  - TimescaleDB 时序优化
  - 自动分区管理
  - 压缩策略
  - 连续聚合

#### MinIO 对象存储
- **职责**: 文件存储、备份归档
- **存储内容**:
  - Parquet 数据文件
  - PDF 报告
  - 模型文件
  - 日志归档
- **特性**:
  - S3 兼容 API
  - 数据加密
  - 生命周期管理
  - 跨区域复制

### 5. 监控层 (Monitoring Layer)

#### Prometheus + Grafana
- **职责**: 指标收集、可视化展示、告警通知
- **监控范围**:
  - 系统指标: CPU、内存、磁盘、网络
  - 应用指标: 请求量、响应时间、错误率
  - 业务指标: 推荐准确率、回测收益
  - 流程指标: 执行时间、成功率

## 核心设计模式

### 1. 微服务架构模式
```python
# 服务间通信示例
class ServiceCommunication:
    def __init__(self):
        self.circuit_breaker = CircuitBreaker(
            failure_threshold=5,
            recovery_timeout=30
        )

    @circuit_breaker
    async def call_ai_recommender(self, params):
        async with aiohttp.ClientSession() as session:
            async with session.post(
                "http://ai_recommender:45002/api/recommend",
                json=params
            ) as response:
                return await response.json()
```

### 2. 事件驱动架构模式
```python
# 事件发布订阅
class EventBus:
    def __init__(self):
        self.subscribers = defaultdict(list)

    def subscribe(self, event_type, handler):
        self.subscribers[event_type].append(handler)

    def publish(self, event):
        for handler in self.subscribers[event.type]:
            asyncio.create_task(handler(event))

# 使用示例
event_bus.subscribe("data_collected", ai_recommender_handler)
event_bus.publish(DataCollectedEvent(symbols=["600519.SZ"]))
```

### 3. CQRS (命令查询职责分离)
```python
# 命令端 - 写操作
class BacktestCommandHandler:
    async def execute_backtest(self, command: ExecuteBacktestCommand):
        # 执行回测逻辑
        result = await self.backtest_engine.run(command.params)

        # 发布事件
        await self.event_bus.publish(BacktestCompletedEvent(
            run_id=command.run_id,
            result=result
        ))

# 查询端 - 读操作
class BacktestQueryHandler:
    async def get_backtest_result(self, query: GetBacktestResultQuery):
        return await self.repository.get_by_run_id(query.run_id)
```

### 4. 领域驱动设计 (DDD)
```python
# 领域实体
class StockRecommendation:
    def __init__(self, symbol: str, weight: float, score: float):
        self.symbol = symbol
        self.weight = weight
        self.score = score
        self.confidence = self._calculate_confidence()

    def _calculate_confidence(self) -> float:
        # 业务逻辑计算置信度
        return min(self.score * 0.8 + 0.2, 1.0)

# 领域服务
class RecommendationService:
    def generate_portfolio(self, recommendations: List[StockRecommendation]) -> Portfolio:
        # 领域业务逻辑
        total_weight = sum(r.weight for r in recommendations)
        if abs(total_weight - 1.0) > 0.01:
            raise InvalidPortfolioWeightError(f"Total weight: {total_weight}")

        return Portfolio(recommendations)
```

## 数据流架构

### 1. 数据采集流
```mermaid
sequenceDiagram
    participant Scheduler as 定时调度器
    participant DC as Data Collector
    participant Tushare as Tushare API
    participant PG as PostgreSQL
    participant MinIO as MinIO

    Scheduler->>DC: 触发数据采集
    DC->>Tushare: 请求行情数据
    Tushare-->>DC: 返回数据
    DC->>DC: 数据清洗和验证
    DC->>PG: 写入实时数据
    DC->>MinIO: 存储原始数据
    DC->>DC: 生成数据质量报告
```

### 2. AI 推荐流
```mermaid
sequenceDiagram
    participant User as 用户
    participant Gateway as API Gateway
    participant LangGraph as LangGraph
    participant AI as AI Recommender
    participant DB as Database

    User->>Gateway: 请求推荐
    Gateway->>LangGraph: 创建流程实例
    LangGraph->>AI: 调用推荐服务
    AI->>DB: 查询历史数据
    DB-->>AI: 返回数据
    AI->>AI: 模型推理
    AI-->>LangGraph: 返回推荐结果
    LangGraph->>DB: 保存推荐结果
    LangGraph-->>Gateway: 返回最终结果
    Gateway-->>User: 返回推荐
```

### 3. 回测执行流
```mermaid
sequenceDiagram
    participant LangGraph as LangGraph
    participant BE as Backtest Engine
    participant PG as PostgreSQL
    participant Cache as Redis Cache
    participant Report as Report Service

    LangGraph->>BE: 启动回测
    BE->>Cache: 检查缓存
    alt 缓存命中
        Cache-->>BE: 返回缓存结果
    else 缓存未命中
        BE->>PG: 查询历史数据
        PG-->>BE: 返回数据
        BE->>BE: 执行回测计算
        BE->>Cache: 缓存结果
    end
    BE-->>LangGraph: 返回回测结果
    LangGraph->>Report: 生成报告
    Report-->>LangGraph: 返回报告URL
```

## 安全架构

### 1. 认证授权
```python
# JWT 认证中间件
class JWTAuthMiddleware:
    def __init__(self, secret_key: str):
        self.secret_key = secret_key

    async def verify_token(self, token: str) -> Dict[str, Any]:
        try:
            payload = jwt.decode(token, self.secret_key, algorithms=["HS256"])
            return payload
        except jwt.ExpiredSignatureError:
            raise AuthenticationError("Token expired")
        except jwt.InvalidTokenError:
            raise AuthenticationError("Invalid token")

# RBAC 权限控制
class PermissionManager:
    def __init__(self):
        self.role_permissions = {
            "admin": ["read", "write", "delete", "manage"],
            "analyst": ["read", "write"],
            "viewer": ["read"]
        }

    def has_permission(self, user_role: str, required_permission: str) -> bool:
        return required_permission in self.role_permissions.get(user_role, [])
```

### 2. 数据加密
```python
# 敏感数据加密
class DataEncryption:
    def __init__(self, key: bytes):
        self.cipher_suite = Fernet(key)

    def encrypt_sensitive_data(self, data: str) -> str:
        return self.cipher_suite.encrypt(data.encode()).decode()

    def decrypt_sensitive_data(self, encrypted_data: str) -> str:
        return self.cipher_suite.decrypt(encrypted_data.encode()).decode()

# 数据库连接加密
database_url = f"postgresql://user:{encrypted_password}@host:5432/db"
```

### 3. API 安全
```python
# 请求限流
class RateLimiter:
    def __init__(self, redis_client):
        self.redis = redis_client

    async def is_allowed(self, key: str, limit: int, window: int) -> bool:
        current = await self.redis.incr(key)
        if current == 1:
            await self.redis.expire(key, window)
        return current <= limit

# 输入验证
from pydantic import BaseModel, validator

class BacktestRequest(BaseModel):
    symbols: List[str]
    start_date: date
    end_date: date

    @validator('symbols')
    def validate_symbols(cls, v):
        if len(v) > 100:
            raise ValueError("Too many symbols")
        return v

    @validator('end_date')
    def validate_date_range(cls, v, values):
        if 'start_date' in values and v <= values['start_date']:
            raise ValueError("End date must be after start date")
        return v
```

## 性能优化策略

### 1. 数据库优化
```sql
-- 分区表设计
CREATE TABLE t_stock_daily (
    symbol VARCHAR(20) NOT NULL,
    trade_date DATE NOT NULL,
    close DECIMAL(10,3),
    volume BIGINT,
    PRIMARY KEY (symbol, trade_date)
) PARTITION BY RANGE (trade_date);

-- 索引优化
CREATE INDEX CONCURRENTLY idx_stock_daily_symbol_date
ON t_stock_daily (symbol, trade_date DESC);

CREATE INDEX CONCURRENTLY idx_ai_recommend_run_id
ON t_ai_recommend (run_id);

-- 查询优化
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM t_stock_daily
WHERE symbol = '600519.SZ'
AND trade_date >= '2024-01-01';
```

### 2. 缓存策略
```python
# Redis 缓存
class CacheManager:
    def __init__(self, redis_client):
        self.redis = redis_client
        self.default_ttl = 3600

    async def get_backtest_result(self, cache_key: str):
        result = await self.redis.get(cache_key)
        return json.loads(result) if result else None

    async def set_backtest_result(self, cache_key: str, result: dict, ttl: int = None):
        await self.redis.setex(
            cache_key,
            ttl or self.default_ttl,
            json.dumps(result)
        )

# 应用级缓存
from functools import lru_cache

class StockDataService:
    @lru_cache(maxsize=1000)
    def get_stock_basic_info(self, symbol: str) -> dict:
        # 查询股票基本信息
        return self.database.query_stock_info(symbol)
```

### 3. 异步处理
```python
# 异步任务队列
import asyncio
from concurrent.futures import ThreadPoolExecutor

class AsyncTaskManager:
    def __init__(self):
        self.executor = ThreadPoolExecutor(max_workers=10)

    async def process_recommendations(self, symbols: List[str]):
        tasks = []
        for symbol in symbols:
            task = asyncio.create_task(
                self.process_single_symbol(symbol)
            )
            tasks.append(task)

        results = await asyncio.gather(*tasks)
        return results

    async def process_single_symbol(self, symbol: str):
        loop = asyncio.get_event_loop()
        return await loop.run_in_executor(
            self.executor,
            self._sync_process_symbol,
            symbol
        )
```

## 容错与高可用

### 1. 服务熔断器
```python
class CircuitBreaker:
    def __init__(self, failure_threshold: int, recovery_timeout: int):
        self.failure_threshold = failure_threshold
        self.recovery_timeout = recovery_timeout
        self.failure_count = 0
        self.last_failure_time = None
        self.state = "CLOSED"  # CLOSED, OPEN, HALF_OPEN

    async def call(self, func, *args, **kwargs):
        if self.state == "OPEN":
            if time.time() - self.last_failure_time > self.recovery_timeout:
                self.state = "HALF_OPEN"
            else:
                raise CircuitBreakerOpenError()

        try:
            result = await func(*args, **kwargs)
            if self.state == "HALF_OPEN":
                self.state = "CLOSED"
                self.failure_count = 0
            return result
        except Exception as e:
            self.failure_count += 1
            self.last_failure_time = time.time()

            if self.failure_count >= self.failure_threshold:
                self.state = "OPEN"
            raise
```

### 2. 重试机制
```python
from tenacity import retry, stop_after_attempt, wait_exponential

@retry(
    stop=stop_after_attempt(3),
    wait=wait_exponential(multiplier=1, min=4, max=10)
)
async def call_external_api(self, url: str, params: dict):
    async with aiohttp.ClientSession() as session:
        async with session.post(url, json=params) as response:
            if response.status == 429:  # Rate limited
                raise RateLimitError()
            response.raise_for_status()
            return await response.json()
```

### 3. 健康检查
```python
# 服务健康检查
class HealthChecker:
    def __init__(self):
        self.checks = {}

    def add_check(self, name: str, check_func):
        self.checks[name] = check_func

    async def check_health(self) -> dict:
        results = {}
        overall_healthy = True

        for name, check_func in self.checks.items():
            try:
                result = await check_func()
                results[name] = {"status": "healthy", "details": result}
            except Exception as e:
                results[name] = {"status": "unhealthy", "error": str(e)}
                overall_healthy = False

        return {
            "status": "healthy" if overall_healthy else "unhealthy",
            "checks": results,
            "timestamp": datetime.utcnow().isoformat()
        }

# 使用示例
health_checker = HealthChecker()
health_checker.add_check("database", check_database_connection)
health_checker.add_check("redis", check_redis_connection)
health_checker.add_check("external_api", check_external_api)
```

## 部署架构

### 1. 容器化部署
```dockerfile
# Dockerfile 示例
FROM python:3.11-slim

WORKDIR /app

# 安装系统依赖
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    && rm -rf /var/lib/apt/lists/*

# 安装 Python 依赖
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# 复制应用代码
COPY . .

# 健康检查
HEALTHCHECK --interval=30s --timeout=30s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:45001/health || exit 1

EXPOSE 45001
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "45001"]
```

### 2. Kubernetes 部署
```yaml
# k8s-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: stock-ai-data-collector
spec:
  replicas: 3
  selector:
    matchLabels:
      app: stock-ai-data-collector
  template:
    metadata:
      labels:
        app: stock-ai-data-collector
    spec:
      containers:
      - name: data-collector
        image: stock-ai/data-collector:latest
        ports:
        - containerPort: 45001
        env:
        - name: DATABASE_URL
          valueFrom:
            secretKeyRef:
              name: stock-ai-secrets
              key: database-url
        - name: TUSHARE_TOKEN
          valueFrom:
            secretKeyRef:
              name: stock-ai-secrets
              key: tushare-token
        resources:
          requests:
            memory: "512Mi"
            cpu: "250m"
          limits:
            memory: "1Gi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /health
            port: 45001
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /ready
            port: 45001
          initialDelaySeconds: 5
          periodSeconds: 5
```

### 3. 服务网格 (可选)
```yaml
# Istio 配置示例
apiVersion: networking.istio.io/v1beta1
kind: VirtualService
metadata:
  name: stock-ai-vs
spec:
  http:
  - match:
    - uri:
        prefix: "/api/v1/"
    route:
    - destination:
        host: stock-ai-gateway
        port:
          number: 45000
    timeout: 30s
    retries:
      attempts: 3
      perTryTimeout: 10s
---
apiVersion: security.istio.io/v1beta1
kind: AuthorizationPolicy
metadata:
  name: stock-ai-authz
spec:
  selector:
    matchLabels:
      app: stock-ai-gateway
  rules:
  - from:
    - source:
        principals: ["cluster.local/ns/default/sa/stock-ai-client"]
```

这个架构设计为 LJWX Stock AI 2.0 提供了坚实的技术基础，确保系统的可扩展性、可靠性和可维护性。