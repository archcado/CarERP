# 智富車庫 ERP ER 圖

以下 ER 圖依 [database_schema_mysql.sql](database_schema_mysql.sql) 產生。

```mermaid
erDiagram
    roles {
        BIGINT role_id PK "角色ID"
        VARCHAR role_code "角色代碼"
        VARCHAR role_name "角色名稱"
    }

    payment_methods {
        BIGINT payment_method_id PK "付款方式ID"
        VARCHAR method_code "付款方式代碼"
        VARCHAR method_name "付款方式名稱"
    }

    customer_sources {
        BIGINT source_id PK "客源ID"
        VARCHAR source_name "客源名稱"
    }

    customer_stages {
        BIGINT stage_id PK "客戶階段ID"
        VARCHAR stage_code "階段代碼"
        VARCHAR stage_name "階段名稱"
        INT sort_order "排序"
    }

    vehicle_inventory_statuses {
        BIGINT inventory_status_id PK "車輛庫存狀態ID"
        VARCHAR status_code "狀態代碼"
        VARCHAR status_name "狀態名稱"
    }

    certification_statuses {
        BIGINT certification_status_id PK "認證狀態ID"
        VARCHAR status_code "認證代碼"
        VARCHAR status_name "認證名稱"
    }

    reconditioning_statuses {
        BIGINT reconditioning_status_id PK "整備狀態ID"
        VARCHAR status_code "狀態代碼"
        VARCHAR status_name "狀態名稱"
    }

    employees {
        BIGINT employee_id PK "員工ID"
        VARCHAR employee_no "員工編號"
        VARCHAR full_name "姓名"
        VARCHAR national_id "身分證字號"
        DATE birth_date "生日"
        VARCHAR mobile_phone "手機"
        VARCHAR email "電子郵件"
        VARCHAR employment_status "在職狀態"
        DATE hire_date "到職日"
        DATE leave_date "離職日"
        TEXT notes "備註"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    user_accounts {
        BIGINT account_id PK "帳號ID"
        VARCHAR username "帳號"
        BIGINT employee_id FK "員工ID"
        BIGINT role_id FK "角色ID"
        VARCHAR password_hash "密碼雜湊"
        TINYINT is_enabled "是否啟用"
        DATETIME last_login_at "最後登入時間"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    customers {
        BIGINT customer_id PK "客戶ID"
        VARCHAR customer_no "客戶編號"
        VARCHAR full_name "客戶姓名"
        VARCHAR email "電子郵件"
        VARCHAR mobile_phone "聯絡電話"
        BIGINT source_id FK "客源ID"
        BIGINT current_stage_id FK "目前階段ID"
        BIGINT current_salesperson_id FK "目前負責業務ID"
        DATE created_date "建立日期"
        TEXT notes "備註"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    customer_preferences {
        BIGINT customer_id PK,FK "客戶ID"
        VARCHAR desired_vehicle_model "偏好車型"
        VARCHAR budget_range "預算區間"
        VARCHAR production_year_range "年份區間"
        VARCHAR color_preference "顏色偏好"
        BIGINT payment_method_id FK "付款方式ID"
        TINYINT loan_assistance_needed "是否需貸款協助"
        TINYINT trade_in_needed "是否需舊換新"
        TEXT extra_requirements "其他需求"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    customer_assignments {
        BIGINT assignment_id PK "分配ID"
        BIGINT customer_id FK "客戶ID"
        BIGINT salesperson_employee_id FK "業務員工ID"
        BIGINT assigned_by_employee_id FK "指派人員工ID"
        DATETIME assigned_at "指派時間"
        DATETIME unassigned_at "解除指派時間"
        TINYINT is_current "是否目前有效"
    }

    customer_stage_history {
        BIGINT customer_stage_history_id PK "客戶階段歷程ID"
        BIGINT customer_id FK "客戶ID"
        BIGINT stage_id FK "階段ID"
        DATETIME started_at "開始時間"
        DATETIME ended_at "結束時間"
        BIGINT changed_by_employee_id FK "異動人ID"
        TEXT notes "備註"
    }

    vehicles {
        BIGINT vehicle_id PK "車輛ID"
        VARCHAR inventory_no "車輛編號"
        VARCHAR plate_number "車牌號碼"
        VARCHAR brand "廠牌"
        VARCHAR model "車型"
        SMALLINT model_year "年份"
        INT mileage_km "里程數"
        VARCHAR color "車色"
        DECIMAL list_price "售價"
        BIGINT inventory_status_id FK "庫存狀態ID"
        VARCHAR image_url "圖片路徑"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    vehicle_registry {
        BIGINT registry_id PK "車籍ID"
        BIGINT vehicle_id FK "車輛ID"
        VARCHAR vin "車身號碼"
        VARCHAR fuel_type "燃料類型"
        INT engine_cc "排氣量"
        BIGINT certification_status_id FK "認證狀態ID"
        VARCHAR registry_status "車況狀態"
        TEXT condition_notes "車況備註"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    vehicle_reconditioning_records {
        BIGINT reconditioning_record_id PK "整備紀錄ID"
        BIGINT vehicle_id FK "車輛ID"
        DATE reconditioning_date "整備日期"
        VARCHAR item_name "整備項目"
        DECIMAL cost_amount "整備費用"
        BIGINT reconditioning_status_id FK "整備狀態ID"
        TEXT notes "備註"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    procurements {
        BIGINT procurement_id PK "採購ID"
        VARCHAR procurement_no "採購編號"
        BIGINT vehicle_id FK "車輛ID"
        VARCHAR plate_number "車牌號碼"
        VARCHAR brand "廠牌"
        VARCHAR model "車型"
        SMALLINT model_year "年份"
        INT engine_cc "排氣量"
        VARCHAR color "車色"
        DECIMAL purchase_price "採購價格"
        DECIMAL cost_amount "成本"
        DATE procurement_date "採購日期"
        BIGINT certification_status_id FK "認證狀態ID"
        TEXT remarks "備註"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    orders {
        BIGINT order_id PK "訂單ID"
        VARCHAR order_no "訂單編號"
        BIGINT customer_id FK "客戶ID"
        BIGINT vehicle_id FK "車輛ID"
        BIGINT salesperson_employee_id FK "業務員工ID"
        DATE order_date "訂單日期"
        VARCHAR order_status "訂單狀態"
        BIGINT payment_method_id FK "付款方式ID"
        DECIMAL sale_price "成交價格"
        DECIMAL deposit_amount "訂金"
        DATE estimated_delivery_date "預計交車日"
        TEXT notes "備註"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    accounting_records {
        BIGINT accounting_record_id PK "帳務ID"
        VARCHAR accounting_no "帳務編號"
        BIGINT order_id FK "訂單ID"
        BIGINT vehicle_id FK "車輛ID"
        BIGINT certification_status_id FK "認證狀態ID"
        DECIMAL purchase_price "收車價"
        DECIMAL prep_cost "整備成本"
        DECIMAL commission_amount "業務抽成"
        DECIMAL sale_price "售價"
        DECIMAL deposit_amount "訂金"
        DECIMAL balance_amount "尾款"
        SMALLINT loan_term_months "貸款期數"
        DATE sale_date "成交日期"
        TEXT remarks "備註"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    document_records {
        BIGINT document_id PK "文件ID"
        VARCHAR document_no "文件編號"
        BIGINT order_id FK "訂單ID"
        BIGINT customer_id FK "客戶ID"
        BIGINT salesperson_employee_id FK "業務員工ID"
        VARCHAR document_type "文件類型"
        VARCHAR file_name "檔名"
        VARCHAR file_path "檔案路徑"
        VARCHAR file_mime_type "檔案格式"
        BIGINT file_size_bytes "檔案大小位元組"
        DATE created_date "建立日期"
        TEXT notes "備註"
        DATETIME created_at "建立時間"
        DATETIME updated_at "更新時間"
    }

    roles ||--o{ user_accounts : "角色"
    employees ||--o| user_accounts : "擁有帳號"

    customer_sources ||--o{ customers : "來源"
    customer_stages ||--o{ customers : "目前階段"
    employees ||--o{ customers : "目前負責業務"
    customers ||--|| customer_preferences : "偏好設定"
    payment_methods ||--o{ customer_preferences : "偏好付款方式"

    customers ||--o{ customer_assignments : "分配紀錄"
    employees ||--o{ customer_assignments : "被分配業務"
    employees ||--o{ customer_assignments : "指派人"

    customers ||--o{ customer_stage_history : "階段歷程"
    customer_stages ||--o{ customer_stage_history : "歷程階段"
    employees ||--o{ customer_stage_history : "異動人"

    vehicle_inventory_statuses ||--o{ vehicles : "庫存狀態"
    vehicles ||--|| vehicle_registry : "車籍"
    certification_statuses ||--o{ vehicle_registry : "認證狀態"
    vehicles ||--o{ vehicle_reconditioning_records : "整備紀錄"
    reconditioning_statuses ||--o{ vehicle_reconditioning_records : "整備狀態"

    vehicles ||--o{ procurements : "採購車輛"
    certification_statuses ||--o{ procurements : "採購認證狀態"

    customers ||--o{ orders : "下訂"
    vehicles ||--o{ orders : "對應車輛"
    employees ||--o{ orders : "負責業務"
    payment_methods ||--o{ orders : "付款方式"

    orders ||--o{ accounting_records : "帳務資料"
    vehicles ||--o{ accounting_records : "帳務車輛"
    certification_statuses ||--o{ accounting_records : "帳務認證狀態"

    orders ||--o{ document_records : "文件"
    customers ||--o{ document_records : "客戶文件"
    employees ||--o{ document_records : "負責業務"
```

## 欄位中文對照

### 基礎字典表

| 資料表 | 欄位 | 中文說明 |
| --- | --- | --- |
| roles | role_id | 角色ID |
| roles | role_code | 角色代碼 |
| roles | role_name | 角色名稱 |
| payment_methods | payment_method_id | 付款方式ID |
| payment_methods | method_code | 付款方式代碼 |
| payment_methods | method_name | 付款方式名稱 |
| customer_sources | source_id | 客源ID |
| customer_sources | source_name | 客源名稱 |
| customer_stages | stage_id | 客戶階段ID |
| customer_stages | stage_code | 階段代碼 |
| customer_stages | stage_name | 階段名稱 |
| customer_stages | sort_order | 排序 |
| vehicle_inventory_statuses | inventory_status_id | 車輛庫存狀態ID |
| vehicle_inventory_statuses | status_code | 狀態代碼 |
| vehicle_inventory_statuses | status_name | 狀態名稱 |
| certification_statuses | certification_status_id | 認證狀態ID |
| certification_statuses | status_code | 認證代碼 |
| certification_statuses | status_name | 認證名稱 |
| reconditioning_statuses | reconditioning_status_id | 整備狀態ID |
| reconditioning_statuses | status_code | 狀態代碼 |
| reconditioning_statuses | status_name | 狀態名稱 |

### 人員與帳號

| 資料表 | 欄位 | 中文說明 |
| --- | --- | --- |
| employees | employee_id | 員工ID |
| employees | employee_no | 員工編號 |
| employees | full_name | 姓名 |
| employees | national_id | 身分證字號 |
| employees | birth_date | 生日 |
| employees | mobile_phone | 手機 |
| employees | email | 電子郵件 |
| employees | employment_status | 在職狀態 |
| employees | hire_date | 到職日 |
| employees | leave_date | 離職日 |
| employees | notes | 備註 |
| employees | created_at | 建立時間 |
| employees | updated_at | 更新時間 |
| user_accounts | account_id | 帳號ID |
| user_accounts | username | 帳號 |
| user_accounts | employee_id | 員工ID |
| user_accounts | role_id | 角色ID |
| user_accounts | password_hash | 密碼雜湊 |
| user_accounts | is_enabled | 是否啟用 |
| user_accounts | last_login_at | 最後登入時間 |
| user_accounts | created_at | 建立時間 |
| user_accounts | updated_at | 更新時間 |

### 客戶相關

| 資料表 | 欄位 | 中文說明 |
| --- | --- | --- |
| customers | customer_id | 客戶ID |
| customers | customer_no | 客戶編號 |
| customers | full_name | 客戶姓名 |
| customers | email | 電子郵件 |
| customers | mobile_phone | 聯絡電話 |
| customers | source_id | 客源ID |
| customers | current_stage_id | 目前階段ID |
| customers | current_salesperson_id | 目前負責業務ID |
| customers | created_date | 建立日期 |
| customers | notes | 備註 |
| customers | created_at | 建立時間 |
| customers | updated_at | 更新時間 |
| customer_preferences | customer_id | 客戶ID |
| customer_preferences | desired_vehicle_model | 偏好車型 |
| customer_preferences | budget_range | 預算區間 |
| customer_preferences | production_year_range | 年份區間 |
| customer_preferences | color_preference | 顏色偏好 |
| customer_preferences | payment_method_id | 付款方式ID |
| customer_preferences | loan_assistance_needed | 是否需貸款協助 |
| customer_preferences | trade_in_needed | 是否需舊換新 |
| customer_preferences | extra_requirements | 其他需求 |
| customer_preferences | created_at | 建立時間 |
| customer_preferences | updated_at | 更新時間 |
| customer_assignments | assignment_id | 分配ID |
| customer_assignments | customer_id | 客戶ID |
| customer_assignments | salesperson_employee_id | 業務員工ID |
| customer_assignments | assigned_by_employee_id | 指派人員工ID |
| customer_assignments | assigned_at | 指派時間 |
| customer_assignments | unassigned_at | 解除指派時間 |
| customer_assignments | is_current | 是否目前有效 |
| customer_stage_history | customer_stage_history_id | 客戶階段歷程ID |
| customer_stage_history | customer_id | 客戶ID |
| customer_stage_history | stage_id | 階段ID |
| customer_stage_history | started_at | 開始時間 |
| customer_stage_history | ended_at | 結束時間 |
| customer_stage_history | changed_by_employee_id | 異動人ID |
| customer_stage_history | notes | 備註 |

### 車輛與車籍

| 資料表 | 欄位 | 中文說明 |
| --- | --- | --- |
| vehicles | vehicle_id | 車輛ID |
| vehicles | inventory_no | 車輛編號 |
| vehicles | plate_number | 車牌號碼 |
| vehicles | brand | 廠牌 |
| vehicles | model | 車型 |
| vehicles | model_year | 年份 |
| vehicles | mileage_km | 里程數 |
| vehicles | color | 車色 |
| vehicles | list_price | 售價 |
| vehicles | inventory_status_id | 庫存狀態ID |
| vehicles | image_url | 圖片路徑 |
| vehicles | created_at | 建立時間 |
| vehicles | updated_at | 更新時間 |
| vehicle_registry | registry_id | 車籍ID |
| vehicle_registry | vehicle_id | 車輛ID |
| vehicle_registry | vin | 車身號碼 |
| vehicle_registry | fuel_type | 燃料類型 |
| vehicle_registry | engine_cc | 排氣量 |
| vehicle_registry | certification_status_id | 認證狀態ID |
| vehicle_registry | registry_status | 車況狀態 |
| vehicle_registry | condition_notes | 車況備註 |
| vehicle_registry | created_at | 建立時間 |
| vehicle_registry | updated_at | 更新時間 |
| vehicle_reconditioning_records | reconditioning_record_id | 整備紀錄ID |
| vehicle_reconditioning_records | vehicle_id | 車輛ID |
| vehicle_reconditioning_records | reconditioning_date | 整備日期 |
| vehicle_reconditioning_records | item_name | 整備項目 |
| vehicle_reconditioning_records | cost_amount | 整備費用 |
| vehicle_reconditioning_records | reconditioning_status_id | 整備狀態ID |
| vehicle_reconditioning_records | notes | 備註 |
| vehicle_reconditioning_records | created_at | 建立時間 |
| vehicle_reconditioning_records | updated_at | 更新時間 |

### 交易、帳務、文件

| 資料表 | 欄位 | 中文說明 |
| --- | --- | --- |
| procurements | procurement_id | 採購ID |
| procurements | procurement_no | 採購編號 |
| procurements | vehicle_id | 車輛ID |
| procurements | plate_number | 車牌號碼 |
| procurements | brand | 廠牌 |
| procurements | model | 車型 |
| procurements | model_year | 年份 |
| procurements | engine_cc | 排氣量 |
| procurements | color | 車色 |
| procurements | purchase_price | 採購價格 |
| procurements | cost_amount | 成本 |
| procurements | procurement_date | 採購日期 |
| procurements | certification_status_id | 認證狀態ID |
| procurements | remarks | 備註 |
| procurements | created_at | 建立時間 |
| procurements | updated_at | 更新時間 |
| orders | order_id | 訂單ID |
| orders | order_no | 訂單編號 |
| orders | customer_id | 客戶ID |
| orders | vehicle_id | 車輛ID |
| orders | salesperson_employee_id | 業務員工ID |
| orders | order_date | 訂單日期 |
| orders | order_status | 訂單狀態 |
| orders | payment_method_id | 付款方式ID |
| orders | sale_price | 成交價格 |
| orders | deposit_amount | 訂金 |
| orders | estimated_delivery_date | 預計交車日 |
| orders | notes | 備註 |
| orders | created_at | 建立時間 |
| orders | updated_at | 更新時間 |
| accounting_records | accounting_record_id | 帳務ID |
| accounting_records | accounting_no | 帳務編號 |
| accounting_records | order_id | 訂單ID |
| accounting_records | vehicle_id | 車輛ID |
| accounting_records | certification_status_id | 認證狀態ID |
| accounting_records | purchase_price | 收車價 |
| accounting_records | prep_cost | 整備成本 |
| accounting_records | commission_amount | 業務抽成 |
| accounting_records | sale_price | 售價 |
| accounting_records | deposit_amount | 訂金 |
| accounting_records | balance_amount | 尾款 |
| accounting_records | loan_term_months | 貸款期數 |
| accounting_records | sale_date | 成交日期 |
| accounting_records | remarks | 備註 |
| accounting_records | created_at | 建立時間 |
| accounting_records | updated_at | 更新時間 |
| document_records | document_id | 文件ID |
| document_records | document_no | 文件編號 |
| document_records | order_id | 訂單ID |
| document_records | customer_id | 客戶ID |
| document_records | salesperson_employee_id | 業務員工ID |
| document_records | document_type | 文件類型 |
| document_records | file_name | 檔名 |
| document_records | file_path | 檔案路徑 |
| document_records | file_mime_type | 檔案格式 |
| document_records | file_size_bytes | 檔案大小位元組 |
| document_records | created_date | 建立日期 |
| document_records | notes | 備註 |
| document_records | created_at | 建立時間 |
| document_records | updated_at | 更新時間 |