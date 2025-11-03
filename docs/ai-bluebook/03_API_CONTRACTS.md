# API 契约定义

### Node: data_collector.fetch
Input: {symbols[], start_date, end_date}
Output: {run_id, rows}
Next: ai_recommender.recommend

### Node: ai_recommender.recommend
Input: {run_id, symbols, price_data}
Output: 推荐结果(JSONB)，写入 t_ai_recommend

### Node: backtest_engine.backtest
Input: {run_id, symbols, weights}
Output: 回测指标与收益曲线(JSONB)

### Node: report_service.report
Input: {run_id}
Output: Markdown 报告 URI, 更新 t_run_audit
