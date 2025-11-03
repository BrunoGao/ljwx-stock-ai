# 数据模型定义

### 表 t_stock_daily
symbol, trade_date, open, close, high, low, volume, amount, source

### 表 t_company_announcement
symbol, title, pub_date, url, summary

### 表 t_ai_recommend
run_id, symbol, recommend_data(JSONB)

### 表 t_backtest_result
run_id, metric(JSONB), curve(JSONB)

### 表 t_run_trace / t_run_audit
用于全流程追踪与审计。
