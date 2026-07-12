# CarERP 帳務整合 Schema v3

本套件以原版 SQL、sales v2 訂單模型、帳務頁面及 JSON 欄位差異分析為依據，整合 Auth、訂單、採購、整備與帳務資料模型。

ZIP 保留專案的 `database/...` 相對路徑。請解壓至 `CarERP_V2` 根目錄。

## 內容

- `roles`、`user_accounts`
- v3 訂單
- 採購與整備資料表
- 七張帳務核心表
- 三個帳務 View
- 正式角色、帳務狀態及明細類型 Seed
- 中文表級及重要欄位 `MS_Description`

## 部署入口

`database/deployment/020_deploy_accounting_schema_v3.sql`

本套件不包含 migration、demo seed、舊版 SQL、Java 或前端檔案。提供 ZIP 時未連線或執行任何資料庫。

## 外部相依

部署前必須先建立：`employees`、`customers`、`vehicles`、`salespersons`、`sales_opportunities`。
