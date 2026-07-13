# CarERP Database v3 說明文件

## 1. 文件目的

本文件僅說明 `CarERP_V2` 專案中 **Database Schema v3** 的資料夾結構、SQL 文件用途、部署入口、模組相依關係與維護規範。

閱讀對象包括後端工程師、資料庫維護者，以及需要執行 v3 Schema 部署與驗證的專案成員。

本文件不展開 v2、Legacy、SSMS 匯出檔或歷史整合腳本的細節。這些內容即使仍存在於 repository，也不應視為 v3 的主要維護來源。

---

## 2. v3 資料庫定位

CarERP v3 使用 SQL Server，並採用模組化 Schema 管理方式。

主要設計原則如下：

- SQL 腳本是資料庫 Schema 的權威來源。
- `database/modules/` 負責維護正式資料表、字典表與 View。
- `database/deployment/` 負責組合 v3 模組與控制部署順序。
- `database/seed/base/` 存放系統必要的基礎資料。
- `database/seed/demo/` 存放展示與測試資料，不屬於正式環境必要內容。
- 主鍵、外鍵、唯一索引與檢核約束用於維持資料一致性。
- Spring Boot／JPA 應依照既有 Schema 映射，不應以 ORM 自動建表取代正式 SQL。

---

## 3. 文件範圍

### 3.1 本文件涵蓋

本文件涵蓋下列 v3 來源：

```text
database/
├─ README_accounting_schema_v3.md
├─ README_remaining_schema_v3.md
├─ README_sales_schema_v3.md
├─ deployment/
├─ modules/
├─ seed/base/
├─ seed/demo/（僅 v3 Seed）
├─ migration/（僅作為轉入 v3 的輔助說明）
└─ reference/（僅 v3 參考切片）
```

### 3.2 本文件不涵蓋

下列內容不列入 v3 正式 Schema 說明：

```text
database/dbo/
database/legacy/
database/dbo/Tables/sales_module_sql_v2/
database/智富車庫ERP_建表腳本_含註解.sql
database/deployment/deploy_sales_demo_extension.sql
```

上述內容可能用於歷史比對、匯出備份、舊版遷移或一次性整合，但不應與 v3 正式部署入口混合執行。

---

## 4. v3 資料夾結構

```text
database/
├─ README_accounting_schema_v3.md
├─ README_remaining_schema_v3.md
├─ README_sales_schema_v3.md
├─ deployment/
│  ├─ 000_deploy_schema_v3.sql
│  ├─ 001_deploy_schema_v3_with_demo.sql
│  ├─ 010_deploy_sales_schema_v3.sql
│  ├─ 011_deploy_sales_views_v3.sql
│  ├─ 020_deploy_accounting_schema_v3.sql
│  ├─ 160_add_extended_properties_v3.sql
│  ├─ 170_add_sales_extended_properties_v3.sql
│  ├─ 180_add_accounting_extended_properties_v3.sql
│  └─ 190_add_remaining_extended_properties_v3.sql
├─ modules/
│  ├─ auth/
│  │  └─ 020_create_auth_tables_v3.sql
│  ├─ shared/
│  │  ├─ employees/
│  │  │  ├─ 001_create_employee_positions_v3.sql
│  │  │  └─ 010_create_employees_v3.sql
│  │  ├─ customers/
│  │  │  ├─ 001_create_customer_sources_v3.sql
│  │  │  ├─ 002_create_customer_statuses_v3.sql
│  │  │  └─ 050_create_customers_v3.sql
│  │  └─ vehicles/
│  │     └─ 030_create_vehicles_v3.sql
│  ├─ sales/
│  │  ├─ dictionaries/
│  │  │  └─ 060_create_sales_dictionaries_v3.sql
│  │  ├─ tables/
│  │  │  ├─ 040_create_salespersons_v3.sql
│  │  │  ├─ 070_create_customer_assignments_v3.sql
│  │  │  ├─ 080_create_sales_opportunities_v3.sql
│  │  │  ├─ 090_create_sales_activities_v3.sql
│  │  │  └─ 100_create_customer_follow_ups_v3.sql
│  │  └─ views/
│  │     └─ 150_create_sales_views_v3.sql
│  ├─ orders/
│  │  └─ 110_create_orders_v3.sql
│  ├─ procurement/
│  │  └─ 120_create_procurement_tables_v3.sql
│  ├─ accounting/
│  │  ├─ 130_create_accounting_tables_v3.sql
│  │  └─ 150_create_accounting_views_v3.sql
│  └─ documents/
│     └─ 140_create_documents_v3.sql
├─ seed/
│  ├─ base/
│  │  ├─ 920_seed_roles_v3.sql
│  │  └─ 930_seed_accounting_dictionaries_v3.sql
│  └─ demo/
│     ├─ 190_seed_demo_salespersons_v3.sql
│     └─ 990_seed_demo_salespersons_v3.sql
├─ migration/
│  ├─ 100_migrate_legacy_customer_codes.sql
│  ├─ 110_migrate_legacy_salesperson_codes.sql
│  └─ 120_migrate_current_assignments.sql
└─ reference/
   ├─ 001_create_employee_positions_v3.sql
   ├─ 010_create_employees_v3.sql
   └─ 040_create_salespersons_v3.sql
```

> `migration/` 與 `reference/` 不屬於正式建庫入口。  
> `seed/demo/` 中未帶 `_v3` 後綴的腳本不列入本文件的 v3 核心範圍，應另行確認其資料模型是否已完全符合 v3。

---

## 5. 資料夾責任總覽

| 資料夾 | 主要責任 | 是否為 v3 正式來源 | 是否由正式部署入口使用 | 備註 |
|---|---|---:|---:|---|
| `database/deployment/` | 組合模組、控制執行順序 | 是 | 是 | v3 部署入口 |
| `database/modules/` | 維護正式資料表、字典與 View | 是 | 是 | v3 Schema 主要維護來源 |
| `database/seed/base/` | 建立系統必要基礎資料 | 是 | 是 | 角色與帳務字典 |
| `database/seed/demo/` | 建立展示與測試資料 | 否 | 僅含 Demo 入口時使用 | 不應預設部署至正式環境 |
| `database/migration/` | 協助既有資料轉換成 v3 規格 | 否 | 否 | 遷移前需人工審核 |
| `database/reference/` | 保存 v3 核心物件的參考切片 | 否 | 否 | 不應取代 `modules/` |
| `database/README_*_v3.md` | 各模組設計說明 | 文件 | 否 | 不執行 SQL |

---

## 6. v3 SQL 文件用途

### 6.1 `database/deployment/`

| 文件 | 用途 | 文件定位 |
|---|---|---|
| `000_deploy_schema_v3.sql` | v3 完整 Schema 的主要部署入口，依序引用各模組、View 與擴充屬性腳本。 | 正式部署入口 |
| `001_deploy_schema_v3_with_demo.sql` | 先執行完整 v3 Schema，再載入指定 Demo Seed。 | Demo 部署入口 |
| `010_deploy_sales_schema_v3.sql` | 部署員工、客戶與業務流程相關 v3 物件。 | 模組部署入口 |
| `011_deploy_sales_views_v3.sql` | 部署業務模組查詢 View。 | View 部署入口 |
| `020_deploy_accounting_schema_v3.sql` | 部署 Auth、訂單、採購、帳務與基礎 Seed。 | 模組部署入口 |
| `160_add_extended_properties_v3.sql` | 補充帳務 View 或相關物件的 SQL Server 擴充說明。 | 正式註解腳本 |
| `170_add_sales_extended_properties_v3.sql` | 補充 Shared Customer 與 Sales Schema 的擴充說明。 | 正式註解腳本 |
| `180_add_accounting_extended_properties_v3.sql` | 補充 Auth、Orders、Procurement 與 Accounting 的擴充說明。 | 正式註解腳本 |
| `190_add_remaining_extended_properties_v3.sql` | 補充 Vehicles 與 Documents 等剩餘模組的擴充說明。 | 正式註解腳本 |

### 6.2 `database/modules/shared/employees/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `001_create_employee_positions_v3.sql` | `employee_positions` | 建立員工職位字典與預設職位資料。 | 無 |
| `010_create_employees_v3.sql` | `employees` | 建立員工主檔、職位外鍵、在職狀態約束與索引。 | `employee_positions` |

### 6.3 `database/modules/shared/customers/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `001_create_customer_sources_v3.sql` | `customer_sources` | 建立客戶來源字典與預設來源。 | 無 |
| `002_create_customer_statuses_v3.sql` | `customer_statuses` | 建立客戶狀態字典與預設狀態。 | 無 |
| `050_create_customers_v3.sql` | `customers` | 建立客戶主檔及來源、狀態外鍵。 | `customer_sources`、`customer_statuses` |

### 6.4 `database/modules/shared/vehicles/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `030_create_vehicles_v3.sql` | `vehicles` | 建立共用車輛主檔。 | 無 |

### 6.5 `database/modules/sales/dictionaries/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `060_create_sales_dictionaries_v3.sql` | `assignment_sources`、`sales_stages`、`opportunity_statuses`、`activity_types`、`lost_reasons`、`follow_up_priorities`、`follow_up_statuses` | 建立業務流程所需的字典表與預設資料。 | 無 |

### 6.6 `database/modules/sales/tables/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `040_create_salespersons_v3.sql` | `salespersons` | 建立業務人員延伸資料，並以 `employee_id` 關聯 `employees`。 | `employees` |
| `070_create_customer_assignments_v3.sql` | `customer_assignments` | 建立客戶分配歷史、目前分配狀態與相關唯一約束。 | `customers`、`salespersons`、`assignment_sources` |
| `080_create_sales_opportunities_v3.sql` | `sales_opportunities` | 建立銷售商機、漏斗階段、狀態與失單原因。 | `customers`、`salespersons`、Sales 字典 |
| `090_create_sales_activities_v3.sql` | `sales_activities` | 建立業務活動與客戶互動紀錄。 | `customers`、`salespersons`、`sales_opportunities`、`activity_types` |
| `100_create_customer_follow_ups_v3.sql` | `customer_follow_ups` | 建立客戶追蹤排程、優先級、狀態與完成資訊。 | `customers`、`salespersons`、`sales_opportunities`、Follow-up 字典 |

### 6.7 `database/modules/sales/views/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `150_create_sales_views_v3.sql` | `vw_sales_*` | 建立業務中心、客戶工作台與銷售流程查詢所需 View。 | Shared、Sales 與 Orders 相關資料表 |

### 6.8 `database/modules/auth/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `020_create_auth_tables_v3.sql` | `roles`、`user_accounts` | 建立 RBAC 角色與登入帳號資料表。 | `employees` |

### 6.9 `database/modules/orders/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `110_create_orders_v3.sql` | `orders` | 建立訂單生命週期、金額、付款與交車相關資料。 | `customers`、`vehicles`、`salespersons`、`sales_opportunities` |

### 6.10 `database/modules/procurement/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `120_create_procurement_tables_v3.sql` | `procurements`、`vehicle_maintenance` | 建立車輛採購與整備維修相關資料表。 | `employees`、`vehicles` |

### 6.11 `database/modules/accounting/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `130_create_accounting_tables_v3.sql` | 帳務字典、銷售帳務、採購帳務、帳務明細、業務佣金 | 建立銷售與採購帳務核心資料表。 | `user_accounts`、`employees`、`orders`、`procurements`、`vehicle_maintenance`、`salespersons` |
| `150_create_accounting_views_v3.sql` | `vw_sales_accounting_summary_v3`、`vw_sales_accounting_ledger_v3`、`vw_purchase_accounting_summary_v3` | 建立帳務彙總與明細查詢 View。 | Accounting、Orders、Procurement、Vehicle、Customer、Employee |

### 6.12 `database/modules/documents/`

| 文件 | 主要物件 | 用途 | 前置依賴 |
|---|---|---|---|
| `140_create_documents_v3.sql` | `documents` | 建立合約、保險、車籍與其他附件的文件主檔。 | `customers`、`employees`、`orders`、`procurements`、`vehicles` |

---

## 7. v3 Seed 說明

### 7.1 基礎 Seed

| 文件 | 主要物件 | 用途 | 正式環境 |
|---|---|---|---:|
| `920_seed_roles_v3.sql` | `roles` | 建立 `ADMIN`、`SALES`、`FINANCE` 等基礎角色。 | 可執行 |
| `930_seed_accounting_dictionaries_v3.sql` | `accounting_statuses`、`accounting_entry_types` | 建立帳務狀態與分錄類型。 | 可執行 |

基礎 Seed 應具備冪等性，重複執行時不應產生重複資料。

### 7.2 Demo Seed

| 文件 | 主要物件 | 用途 | 正式環境 |
|---|---|---|---:|
| `190_seed_demo_salespersons_v3.sql` | `employees`、`salespersons` | 建立展示用員工與業務人員資料。 | 不建議 |
| `990_seed_demo_salespersons_v3.sql` | `employees`、`salespersons` | 建立或更新展示用業務資料。 | 不建議 |

`190` 與 `990` 的責任可能重疊。正式使用前應由團隊決定單一權威 Demo Seed，避免兩份檔案同時維護相同資料。

---

## 8. v3 正式部署流程

### 8.1 完整部署入口

正式空白資料庫應優先使用：

```text
database/deployment/000_deploy_schema_v3.sql
```

需要展示資料時，才使用：

```text
database/deployment/001_deploy_schema_v3_with_demo.sql
```

### 8.2 核心部署順序

```text
employee_positions
    ↓
employees
    ↓
salespersons

customer_sources + customer_statuses
    ↓
customers

sales dictionaries
    ↓
customer_assignments
    ↓
sales_opportunities
    ↓
sales_activities
    ↓
customer_follow_ups

vehicles
    ↓
orders
    ↓
procurements + vehicle_maintenance

roles + user_accounts
    ↓
accounting tables

documents
    ↓
views
    ↓
extended properties
```

實際執行順序仍以 `database/deployment/000_deploy_schema_v3.sql` 的 `:r` 引用順序為準。

### 8.3 SQLCMD 要求

v3 部署入口使用 SQLCMD `:r` 引用其他腳本，因此應透過 `sqlcmd`，或在 SSMS 開啟 SQLCMD Mode 執行。

PowerShell 範例：

```powershell
Set-Location "C:\Users\User\Desktop\program\CarERP_V2"

sqlcmd `
  -S ".\SQLEXPRESS" `
  -U sa `
  -P "<PASSWORD>" `
  -d "CarERP" `
  -b `
  -I `
  -f 65001 `
  -i ".\database\deployment\000_deploy_schema_v3.sql"
```

不得將真實密碼提交至 repository。

### 8.4 可攜性注意事項

部分 v3 腳本可能包含：

```sql
USE [CarERP];
```

這會使 `sqlcmd -d <其他資料庫>` 無法完全控制目標資料庫。若要部署至 `CarERP_REBUILD_TEST` 等測試資料庫，應先確認所有 v3 腳本是否寫死資料庫名稱。

---

## 9. v3 模組相依關係

```mermaid
flowchart TD
    EP["employee_positions"] --> E["employees"]
    E --> SP["salespersons"]

    E --> UA["user_accounts"]
    R["roles"] --> UA

    CS["customer_sources"] --> C["customers"]
    CST["customer_statuses"] --> C

    SP --> CA["customer_assignments"]
    C --> CA
    AS["assignment_sources"] --> CA

    C --> SO["sales_opportunities"]
    SP --> SO
    SD["sales dictionaries"] --> SO

    C --> SA["sales_activities"]
    SP --> SA
    SO --> SA

    C --> FU["customer_follow_ups"]
    SP --> FU
    SO --> FU

    V["vehicles"] --> O["orders"]
    C --> O
    SP --> O
    SO --> O

    V --> P["procurements"]
    E --> P

    V --> VM["vehicle_maintenance"]
    E --> VM

    O --> AC["accounting tables"]
    P --> AC
    VM --> AC
    E --> AC
    UA --> AC
    SP --> AC

    C --> D["documents"]
    E --> D
    O --> D
    P --> D
    V --> D
```

### 9.1 模組層級依賴

| 模組 | 主要依賴 |
|---|---|
| `auth` | `shared/employees` |
| `sales` | `shared/employees`、`shared/customers`、Sales 字典 |
| `orders` | `shared/customers`、`shared/vehicles`、`sales` |
| `procurement` | `shared/employees`、`shared/vehicles` |
| `accounting` | `auth`、`orders`、`procurement`、`sales` |
| `documents` | Customers、Employees、Orders、Procurement、Vehicles |

---

## 10. v3 員工、業務與登入模型

v3 的正式責任分工如下：

```text
employee_positions
    ↓
employees
    ├─ salespersons
    └─ user_accounts
           ↓
         roles
```

### 10.1 `employees`

`employees` 是員工主檔，負責：

- 員工識別
- 姓名與聯絡資料
- 職位
- 到職資訊
- 在職狀態

### 10.2 `salespersons`

`salespersons` 是業務人員延伸資料，透過：

```text
salespersons.employee_id -> employees.employee_id
```

關聯員工主檔。

### 10.3 `user_accounts`

`user_accounts` 是登入帳號主體，負責：

- 登入帳號
- 密碼雜湊
- 帳號狀態
- 角色
- 與員工主檔的關聯

登入欄位不應重新放回 `employees`，避免員工主檔與驗證資訊耦合。

### 10.4 `employee` 單數表

v3 正式 SQL 的員工主表名稱是：

```text
employees
```

本文件不將 `employee` 單數表視為 v3 Schema 的一部分。若實際資料庫仍存在 `dbo.employee`，應先確認其來源與使用模組，不應僅依表名直接刪除。

---

## 11. Reference 與 Migration 的定位

### 11.1 `database/reference/`

`reference/` 中的 v3 文件僅供核心 Schema 切片比對：

- `001_create_employee_positions_v3.sql`
- `010_create_employees_v3.sql`
- `040_create_salespersons_v3.sql`

正式維護與部署仍應以：

```text
database/modules/
database/deployment/
```

為準。

### 11.2 `database/migration/`

`migration/` 用於將既有資料轉換成 v3 規格，例如：

- 客戶代碼統一
- 業務代碼統一
- 目前客戶分配資料轉換

Migration 不應自動納入全新空白資料庫的建庫流程。執行前必須確認來源資料、轉換規則、唯一約束與回復策略。

---

## 12. 維護規範

1. 新增正式 v3 資料表時，應放在 `database/modules/<domain>/`。
2. 檔名應使用三位數順序與 `_v3.sql` 後綴，例如：
   ```text
   070_create_customer_assignments_v3.sql
   ```
3. 每份正式 SQL 應在檔頭標示：
   - `Purpose`
   - `Module`
   - `Dependencies`
   - `Depended by`
   - 建議執行順序
4. 新增模組腳本後，必須同步更新 `database/deployment/`。
5. Schema、View、Base Seed 與 Demo Seed 必須分離。
6. 不應讓兩份正式腳本同時建立同名物件。
7. 不應將 Reference、匯出檔或歷史腳本混入 v3 部署入口。
8. 調整主鍵、外鍵或唯一約束時，必須同步檢查部署順序。
9. 正式 SQL 應在空白資料庫測試完整部署。
10. 若腳本需要支援多環境，應避免寫死 `USE [CarERP]`。
11. Hibernate/JPA 應使用 `validate` 或不管理 Schema，不應自動建立 v3 正式資料表。
12. 所有 Demo Seed 都不得包含正式環境密碼或真實個人資料。

---

## 13. 常用檢查指令

### 13.1 列出 v3 SQL

```powershell
Set-Location "C:\Users\User\Desktop\program\CarERP_V2"

Get-ChildItem .\database -Recurse -Filter "*_v3.sql"
```

### 13.2 搜尋 v3 主要資料庫物件

```powershell
rg -n "CREATE TABLE|CREATE VIEW|FOREIGN KEY|REFERENCES|:r" `
  .\database\deployment `
  .\database\modules `
  .\database\seed
```

### 13.3 搜尋員工與登入模型

```powershell
rg -n "employee_positions|employees|salespersons|user_accounts|roles" `
  .\database\deployment `
  .\database\modules `
  .\database\seed
```

### 13.4 檢查部署入口

```powershell
Get-Content .\database\deployment\000_deploy_schema_v3.sql
Get-Content .\database\deployment\001_deploy_schema_v3_with_demo.sql
```

### 13.5 Git 變更檢查

```powershell
git branch --show-current
git status --short
git diff -- database/README.md
git diff --name-only
```

---

## 14. 待團隊確認事項

1. `190_seed_demo_salespersons_v3.sql` 與 `990_seed_demo_salespersons_v3.sql` 應保留哪一份作為唯一 Demo Seed。
2. 所有 v3 腳本是否都應移除硬編碼的 `USE [CarERP]`。
3. `reference/` 是否持續同步維護，或改為固定版本快照。
4. Migration 是否需要建立獨立執行入口與驗證腳本。
5. Auth Java Entity 是否已完全對齊 `employees + user_accounts + roles`。
6. 是否需要建立 `database/verify/`，統一放置 Schema、外鍵、索引與 Seed 驗證 SQL。
7. 未帶 `_v3` 後綴的 Demo Seed 是否已完全符合 v3 欄位與代碼規則。
