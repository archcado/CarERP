# 業務模組 SQL V2｜繁體中文註解版

本資料夾是在「不修改現有前端 HTML、JavaScript 與 JSON 欄位格式」的前提下，整理出的 SQL Server 業務模組建表腳本。

這一版保留原有資料表結構與商業邏輯，主要增加：

- 檔案用途與模組責任說明
- 前端欄位對應
- 主外鍵與資料生命週期說明
- CHECK、UNIQUE、filtered index 的設計原因
- Spring Boot／API 實作注意事項
- 執行順序與資料遷移提醒

---

## 一、模組資料流

```text
employees
    └── salespersons
            ├── customer_assignments
            │       └── customers
            ├── sales_opportunities
            │       ├── sales_activities
            │       ├── customer_follow_ups
            │       └── orders
            └── orders
```

主要商業流程：

```text
建立客戶
→ 分配負責業務
→ 建立銷售商機
→ 更新銷售漏斗階段
→ 新增互動紀錄與追蹤工作
→ 商機成交後建立訂單
→ 由訂單統計正式成交數與成交金額
```

---

## 二、檔案用途

### 100_create_customer_sources_v2.sql

建立客戶來源字典，例如官方網站、LINE、Facebook、Google、門市來客與轉介紹。

對應前端欄位：

```text
customers.customerSource
```

### 110_create_customer_statuses_v2.sql

建立客戶主檔狀態字典。

客戶狀態描述客戶是否仍適合經營；它不等於某一筆商機是否成交或流失。

### 120_create_employees_v2.sql

建立全公司共用員工主檔，保存姓名、聯絡方式、職位、到職日、生日、頭像與任職狀態。

業務專屬設定不放在此表，而由 `salespersons` 管理。

### 130_create_salespersons_v2.sql

建立業務人員延伸表。

主要保存：

- 前端使用的業務編號 `S001`
- 最大進行中商機量
- 是否接受客戶分配

### 140_create_customers_v2.sql

建立客戶主檔。

新增目前前端已使用的：

- 最低預算
- 最高預算
- 偏好品牌
- 偏好車型

客戶目前負責業務由 `customer_assignments` 判斷，不再只依賴客戶主檔中的單一欄位。

### 150_create_sales_dictionaries_v2.sql

建立業務流程相關字典：

- 六階段銷售漏斗
- 商機狀態
- 活動類型
- 客戶分配來源
- 商機流失原因
- 追蹤工作狀態
- 追蹤優先度

所有代碼均沿用目前前端 JSON，避免新增轉換規則。

### 160_create_customer_assignments_v2.sql

建立客戶分配歷史表。

支援：

- 首次分配
- 重新分配
- 自動平均分配
- 分配來源稽核
- 業務負載計算
- 保留歷史交接紀錄

`ux_customer_assignments_current_customer` 保證同一位客戶只能有一筆目前有效分配。

### 170_create_sales_opportunities_v2.sql

建立銷售商機與漏斗資料表。

支援：

- 六階段漏斗
- 進行中、成交、流失、取消
- 預估金額與報價金額
- 預計成交日
- 流失階段與流失原因
- 個人與全體銷售漏斗

### 180_create_sales_activities_v2.sql

建立已經發生的客戶互動歷史。

例如：

- 電話聯絡
- 訊息聯繫
- 到店看車
- 試乘
- 報價
- 合約討論

本表保存歷史事實，不負責未來排程。

### 190_create_customer_follow_ups_v2.sql

建立未來追蹤工作與行事曆資料。

支援：

- 今日待聯絡
- 逾期追蹤
- 尚未安排
- 本週已完成
- 月曆、週曆與清單模式
- 快速完成與取消追蹤

「今日」與「逾期」是依時間動態計算，不是永久資料庫狀態。

### 200_create_orders_v2.sql

建立正式銷售訂單。

本次補上：

- 商機來源 `opportunity_id`
- 正式成交金額 `total_amount`
- 完成時間
- 取消時間

業務中心的正式成交數與成交金額應以訂單為權威來源，而非只依賴商機報價金額。

### 210_create_sales_frontend_views_v2.sql

建立前端相容 View。

View 將資料庫 snake_case 欄位映射為目前 JavaScript／JSON 使用的 camelCase 欄位，例如：

```text
salesperson_id → employeeId
salesperson_id → ownerEmployeeId
expected_amount → expectedAmount
scheduled_at → scheduledAt
```

現有前端可維持欄位名稱不變；Spring Boot 可直接查詢 View，或建立相同欄位的 DTO。

---

## 三、執行順序

執行前必須先存在：

- `employee_positions`
- `vehicles`

再依序執行：

1. `100_create_customer_sources_v2.sql`
2. `110_create_customer_statuses_v2.sql`
3. `120_create_employees_v2.sql`
4. `130_create_salespersons_v2.sql`
5. `140_create_customers_v2.sql`
6. `150_create_sales_dictionaries_v2.sql`
7. `160_create_customer_assignments_v2.sql`
8. `170_create_sales_opportunities_v2.sql`
9. `180_create_sales_activities_v2.sql`
10. `190_create_customer_follow_ups_v2.sql`
11. `200_create_orders_v2.sql`
12. `210_create_sales_frontend_views_v2.sql`

---

## 四、前端頁面對應

| 前端頁面 | 主要資料表 |
|---|---|
| `sales-center.html/js` | employees、salespersons、customer_assignments、orders |
| `customer-distribute.html/js` | customers、salespersons、customer_assignments |
| `personal-sales-funnel.html/js` | sales_opportunities、sales_stages、orders |
| `salesperson-customers.html/js` | customers、sales_opportunities、sales_activities、customer_follow_ups |

---

## 五、重要實作原則

### 1. 重新分配必須使用 Transaction

重新分配時應在同一個交易中：

```text
關閉舊分配
→ 寫入解除時間
→ 建立新分配
→ 完成交易
```

其中任何一步失敗都必須 Rollback。

### 2. 商機與訂單不要互相強制提前存在

正確流程是：

```text
先建立商機
→ 商機成交
→ 再建立訂單
→ orders.opportunity_id 回指來源商機
```

### 3. 成交金額以訂單為準

```text
sales_opportunities.quoted_amount
= 業務報價與預估

orders.total_amount
= 正式成交金額
```

### 4. updated_at 不會自動更新

SQL Server 的 `DEFAULT (SYSDATETIME())` 只會在 INSERT 時填值。

UPDATE 時應透過：

- Spring Data JPA Auditing
- Service 層主動寫入
- 或資料庫 Trigger

更新 `updated_at`。

### 5. 不要刪除歷史交易資料

下列資料應以狀態或結束時間保存，不建議直接刪除：

- 客戶分配歷史
- 銷售商機
- 銷售活動
- 追蹤工作
- 訂單
- 離職業務

---

## 六、既有資料庫遷移注意事項

這組腳本屬於「乾淨建庫用 CREATE TABLE 版本」，不是保留正式資料的 `ALTER TABLE` migration。

如果資料庫中已有資料，請勿直接刪除舊表。

應另外建立 migration，處理：

```text
CUS001 → C001
SAL001 → S001
舊 customers.assigned_salesperson_id → customer_assignments
舊 sales_opportunities.order_id → orders.opportunity_id
舊商機資料 → 補齊 stage_code 與 status_code
```

遷移前應先：

1. 完整備份資料庫。
2. 檢查所有外鍵引用。
3. 建立舊代碼與新代碼對照表。
4. 以 Transaction 執行轉換。
5. 執行資料完整性查詢。
6. 確認前端 API 回傳欄位未改變。

---

## 七、建議 Spring Boot 分層

```text
Controller
→ Service
→ Repository
→ Entity / Projection / DTO
```

建議至少建立：

- `Employee`
- `Salesperson`
- `Customer`
- `CustomerAssignment`
- `SalesOpportunity`
- `SalesActivity`
- `CustomerFollowUp`
- `Order`

寫入流程應操作 Entity；查詢列表與統計可使用 DTO Projection 或前端相容 View。
