# Sales JSON Data Dictionary

## 1) Purpose

本文件定義業務管理模組的假資料結構、欄位規範、關聯與驗證原則。  
資料來源路徑：

- `assets/data/sales/employees.json`
- `assets/data/sales/customers.json`
- `assets/data/sales/sales-opportunities.json`
- `assets/data/sales/customer-assignments.json`
- `assets/data/sales/sales-activities.json`
- `assets/data/sales/sales-dictionaries.json`

資料存取 Service：

- `assets/js/services/sales-data-service.js`

---

## 2) Entity Relationship

```mermaid
erDiagram
    EMPLOYEE ||--o{ CUSTOMER_ASSIGNMENT : receives
    CUSTOMER ||--o{ CUSTOMER_ASSIGNMENT : assigned
    CUSTOMER ||--o{ SALES_OPPORTUNITY : creates
    EMPLOYEE ||--o{ SALES_OPPORTUNITY : owns
    SALES_OPPORTUNITY ||--o{ SALES_ACTIVITY : contains
    CUSTOMER ||--o{ SALES_ACTIVITY : participates
```

---

## 3) JSON Definitions

## employees.json

用途：業務主檔（不含可計算 KPI）。

| Field | Type | Required | Key | Allowed / Rule | Computed |
|---|---|---:|---|---|---|
| employeeId | string | Y | PK | 唯一字串 ID | N |
| employeeCode | string | Y |  | 代碼 | N |
| name | string | Y |  | 顯示名稱 | N |
| jobTitle | string | Y |  | 職稱 | N |
| department | string | Y |  | `sales` | N |
| employmentStatus | string | Y |  | 參照 dictionary: `employmentStatuses` | N |
| phone | string | Y |  | 電話格式由前端自行驗證 | N |
| email | string | Y |  | Email | N |
| hireDate | string | Y |  | `YYYY-MM-DD` | N |
| birthDate | string | Y |  | `YYYY-MM-DD` | N |
| avatarUrl | string | Y |  | 相對圖片路徑 | N |
| note | string | N |  | 備註 | N |
| terminatedAt | string\|null | N |  | ISO 8601；在職為 null | N |

範例：

```json
{
  "employeeId": "S001",
  "employmentStatus": "active",
  "hireDate": "2023-03-01",
  "terminatedAt": null
}
```

---

## customers.json

用途：客戶主檔（不含 lastContactAt 等可由 activity 推導欄位）。

| Field | Type | Required | Key | Allowed / Rule | Computed |
|---|---|---:|---|---|---|
| customerId | string | Y | PK | 唯一字串 ID | N |
| name | string | Y |  | 客戶名稱 | N |
| phone | string | Y |  | 電話 | N |
| email | string\|null | N |  | 可為 null | N |
| customerSource | string | Y |  | 參照 dictionary: `customerSources` | N |
| budgetMin | number | Y |  | 新台幣整數 | N |
| budgetMax | number | Y |  | 新台幣整數 | N |
| preferredBrand | string | Y |  | 偏好品牌 | N |
| preferredModel | string | Y |  | 偏好車型 | N |
| customerStatus | string | Y |  | 參照 dictionary: `customerStatuses` | N |
| createdAt | string | Y |  | ISO 8601 | N |
| note | string | N |  | 備註 | N |

---

## sales-opportunities.json

用途：商機（stage 與 status 分離）。

| Field | Type | Required | Key | Allowed / Rule | Computed |
|---|---|---:|---|---|---|
| opportunityId | string | Y | PK | 唯一字串 ID | N |
| customerId | string | Y | FK | -> customers.customerId | N |
| ownerEmployeeId | string | Y | FK | -> employees.employeeId | N |
| stage | string | Y |  | 參照 dictionary: `salesStages` | N |
| status | string | Y |  | `open`/`won`/`lost`/`cancelled` | N |
| expectedAmount | number | Y |  | 新台幣整數 | N |
| quotedAmount | number\|null | N |  | 新台幣整數 | N |
| probability | number | Y |  | 0~100 | N |
| createdAt | string | Y |  | ISO 8601 | N |
| expectedCloseDate | string | Y |  | `YYYY-MM-DD` | N |
| closedAt | string\|null | N |  | won/lost 必填，open 可為 null | N |
| lostReasonCode | string\|null | N |  | 參照 dictionary: `lostReasonCodes` | N |
| note | string | N |  | 備註 | N |

規則：

- `status = "won"` 必須有 `closedAt`
- `status = "lost"` 必須有 `closedAt`
- `stage = "dealClosed"` 必須搭配 `status = "won"`

---

## customer-assignments.json

用途：客戶分配歷程（保留歷史）。

| Field | Type | Required | Key | Allowed / Rule | Computed |
|---|---|---:|---|---|---|
| assignmentId | string | Y | PK | 唯一字串 ID | N |
| customerId | string | Y | FK | -> customers.customerId | N |
| employeeId | string | Y | FK | -> employees.employeeId | N |
| assignedAt | string | Y |  | ISO 8601 | N |
| unassignedAt | string\|null | N |  | 結束指派時間 | N |
| isCurrent | boolean | Y |  | 同 customer 僅可 1 筆 true | N |
| assignmentSource | string | Y |  | 參照 dictionary: `assignmentSources` | N |
| note | string | N |  | 備註 | N |

---

## sales-activities.json

用途：聯絡/追蹤/看車/報價等活動紀錄。

| Field | Type | Required | Key | Allowed / Rule | Computed |
|---|---|---:|---|---|---|
| activityId | string | Y | PK | 唯一字串 ID | N |
| customerId | string | Y | FK | -> customers.customerId | N |
| opportunityId | string | Y | FK | -> sales-opportunities.opportunityId | N |
| employeeId | string | Y | FK | -> employees.employeeId | N |
| activityType | string | Y |  | 參照 dictionary: `activityTypes` | N |
| activityAt | string | Y |  | ISO 8601 | N |
| nextFollowUpAt | string\|null | N |  | ISO 8601 | N |
| summary | string | Y |  | 摘要 | N |
| note | string | N |  | 備註 | N |

可計算欄位（不直接儲存）：

- `lastContactAt`：從活動 `activityAt` 取最新
- `nextFollowUpAt`（有效值）：可由最新活動推導

---

## sales-dictionaries.json

用途：固定選項與顯示文字，不存交易資料。

包含：

- `salesStages`
- `opportunityStatuses`
- `customerSources`
- `activityTypes`
- `employmentStatuses`
- `customerStatuses`
- `assignmentSources`
- `lostReasonCodes`

---

## 4) Computed Metrics (Service)

下列欄位由 `sales-data-service.js` 計算，不儲存在 JSON：

- 業務中心摘要
  - 在職業務人數
  - 本月成交車輛數
  - 本月成交金額
  - 本月總獎金（目前回傳 `null`，因缺 commission 規則）
- 個人業務摘要
  - 目前分配客戶數
  - 進行中商機數
  - 本月成交數
  - 本月成交金額
  - 逾期追蹤客戶數
- 銷售漏斗
  - 各階段案件數
  - 相鄰階段轉換率
  - 成交轉換率（分母：`newCustomer` 階段案件數）
  - 最大流失階段

---

## 5) Development Test Method

建議直接在瀏覽器 Console 測試（ES module）：

```js
const svc = await import("/assets/js/services/sales-data-service.js");
await svc.getEmployees();
await svc.getCustomersByEmployeeId("S001");
await svc.getUnassignedCustomers();
await svc.getEmployeeSalesSummary("S001");
await svc.getSalesFunnelSummary();
```

---

## 6) Runtime Notes

- JSON 檔案必須透過 HTTP Server 載入（例如 VS Code Live Server）。
- 不建議直接以 `file://` 開啟 HTML（`fetch` 可能被瀏覽器限制）。
- 建議從專案根目錄 `智富車庫ERP_v3` 啟動 Live Server。
- 測試 URL 範例：
  - `http://127.0.0.1:5500/pages/sales-center/sales-center.html`
  - `http://127.0.0.1:5500/pages/sales-center/salesperson-customers.html`
- 本階段不需要安裝 Node.js 套件。

---

## 7) Future Backend Table Mapping (Direction)

- `employees.json` -> `employee` master table
- `customers.json` -> `customer` master table
- `sales-opportunities.json` -> `sales_opportunity` transaction table
- `customer-assignments.json` -> `customer_assignment_history` transaction table
- `sales-activities.json` -> `sales_activity` transaction table
- `sales-dictionaries.json` -> dictionary / lookup tables
