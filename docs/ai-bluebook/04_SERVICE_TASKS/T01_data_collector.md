# T01 Data Collector 实现任务
采集 Tushare 行情 + 财经公告数据并写入 PostgreSQL。
输入: POST /fetch {"symbol":"600519.SZ"}
输出: {"status":"ok","rows":123,"run_id":"2025-11-03-stockai-001"}
依赖: tushare, requests, sqlalchemy, pandas
