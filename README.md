# 智富車庫 CarERP

[![CarERP CI](https://github.com/cindy99079-glitch/CarERP_V2/actions/workflows/ci.yml/badge.svg)](https://github.com/cindy99079-glitch/CarERP_V2/actions/workflows/ci.yml)

智富車庫 CarERP 是一套以二手車經銷商內部作業為情境的 ERP／Dealer Management System。系統整合車籍、客戶、銷售漏斗、訂單、採購、帳務、文件與帳號權限，目的在於將分散的作業資料串接成可追蹤的跨模組流程。

本專案為大專專題與系統整合展示用途，不應直接視為可投入正式營運的產品。

## 目錄

- [智富車庫 CarERP](#智富車庫-carerp)
  - [目錄](#目錄)
  - [系統定位](#系統定位)
  - [系統解決的問題](#系統解決的問題)
  - [核心功能與模組](#核心功能與模組)
  - [主要商業流程](#主要商業流程)
    - [車輛生命週期](#車輛生命週期)
    - [銷售漏斗](#銷售漏斗)
  - [系統角色及權限範圍](#系統角色及權限範圍)
  - [技術架構](#技術架構)
  - [前後端資料流](#前後端資料流)
  - [開發環境需求](#開發環境需求)
  - [安裝與啟動步驟](#安裝與啟動步驟)
  - [SQL Server 資料庫初始化順序](#sql-server-資料庫初始化順序)
    - [建議方式：完整 Demo 資料](#建議方式完整-demo-資料)
    - [分段 Seed](#分段-seed)
  - [環境變數設定範例](#環境變數設定範例)
  - [啟動與登入](#啟動與登入)
    - [啟動 Spring Boot](#啟動-spring-boot)
    - [Demo 帳號](#demo-帳號)
  - [API 路徑概覽](#api-路徑概覽)
  - [專案目錄結構](#專案目錄結構)
  - [測試方式](#測試方式)
  - [GitHub Actions CI 說明](#github-actions-ci-說明)
  - [安全注意事項](#安全注意事項)
  - [目前限制與未來擴充方向](#目前限制與未來擴充方向)

## 系統定位

系統以二手車商的「收車、整備、銷售、交車與帳務」作業為主軸，提供三項整合能力：

1. **主檔管理**：集中管理車輛、客戶、人員與帳號資料。
2. **流程管理**：追蹤車輛狀態、客戶分配、銷售階段、訂單、文件與付款資料。
3. **管理資訊**：依角色呈現儀表板、業務績效、庫存及帳務摘要。

## 系統解決的問題

二手車經銷商的日常作業通常分散在多個工具或紙本表單中：業務人員、會計、採購與管理人員各自維護資料，造成資訊不一致、流程無法追蹤的問題。CarERP 透過統一的資料庫與角色化 API，解決以下痛點：

- **車輛狀態不透明**：從收車、整備到成交，每個狀態均有對應紀錄與轉換限制。
- **客戶跟進散亂**：銷售漏斗與追蹤排程整合，業務人員只能操作自己負責的客戶資料。
- **跨模組資料分離**：訂單、文件、帳務與採購共用同一套車輛與客戶主檔，避免重複輸入與資料不一致。
- **權限管理不明確**：RBAC 以角色代碼精確限制各端點的存取，前端隱藏選單不取代後端授權。

## 核心功能與模組

| 模組           | 主要功能                                                                     |
| -------------- | ---------------------------------------------------------------------------- |
| 儀表板         | 依登入角色提供車況、待辦、訂單、銷售與帳務摘要                               |
| 車籍與車輛管理 | 車籍建檔、多張照片管理、狀態流轉、車牌查詢、刪除前依賴檢查與整備紀錄 CRUD   |
| 客戶管理       | 客戶建檔、關鍵字查詢、個資欄位管理與匯出                                     |
| 業務中心       | 業務人員 CRUD、客戶分配（僅 ADMIN）、個人工作台、追蹤活動、績效摘要與銷售漏斗 |
| 訂單管理       | 訂單建立、查詢、修改、刪除與 PDF 列印預覽                                    |
| 採購管理       | 車源與採購案件查詢（唯讀，資料由 Schema 與 Seed 維護）                       |
| 帳務管理       | 收車與售車帳務摘要、分錄明細（唯讀查詢）                                     |
| 文件管理       | 售車／收車文件建立、PDF 上傳、客戶與業務簽名上傳、文件授權與文件檔案讀取     |
| 帳號管理       | 帳號建立、角色指派、啟停用、密碼變更（驗舊密碼）與忘記密碼（Gmail 驗證碼）  |

## 主要商業流程

### 車輛生命週期

```text
車籍建立
  → 收車／採購
  → 整備與車況紀錄
  → 庫存上架
  → 建立銷售訂單
  → 文件簽署
  → 成交與帳務入帳
```

### 銷售漏斗

銷售漏斗共六個階段，以英文代碼儲存於資料庫，階段推進受 Service 層政策強制執行：

| 代碼                       | 中文說明         | 可操作者     |
| -------------------------- | ---------------- | ------------ |
| `assignedCustomer`         | 已分配客戶       | SALES        |
| `requirementConfirmed`     | 需求已確認       | SALES        |
| `storeExperienceCompleted` | 已到店體驗       | SALES        |
| `quotationSent`            | 報價已送出       | SALES        |
| `contractSigned`           | 合約已簽署       | 系統自動推進 |
| `dealCompleted`            | 交易已完成       | 系統自動推進 |

業務人員每次僅能往前推進一個階段；不可跳階、不可倒退；`contractSigned` 與 `dealCompleted` 僅由系統在訂單或文件完成後自動設定。

## 系統角色及權限範圍

系統以 Spring Security、JJWT 與 `@PreAuthorize` 方法層註解實作 RBAC，採無狀態 JWT 驗證。受保護 API 需在請求標頭提供有效 JWT：

```http
Authorization: Bearer <token>
```

| 角色代碼     | 主要權限範圍                                                          |
| ------------ | --------------------------------------------------------------------- |
| `ADMIN`      | 帳號管理、業務人員 CRUD、客戶分配、跨模組讀取與所有允許的寫入操作    |
| `SALES`      | 自身負責的客戶、追蹤活動、銷售商機漏斗、訂單與允許的車輛查詢          |
| `ACCOUNTING` | 採購查詢、帳務查詢、文件管理及允許的車輛查詢與管理操作                |

實際授權以 `SecurityConfig`（路由層）與 Controller / Service 層資料範圍檢查（業務層）雙重控制。SALES 角色查詢自身資料的端點會驗證請求的 `salespersonId` 是否與登入者相符。

## 技術架構

| 層級       | 技術                                                              |
| ---------- | ----------------------------------------------------------------- |
| 後端       | Java 21、Spring Boot 4.1.0、Spring MVC                            |
| 資料存取   | Spring Data JPA、Spring Data JDBC、JdbcTemplate（三種並用）       |
| 驗證與授權 | Spring Security（STATELESS）、JJWT 0.12.6、jbcrypt 0.4（BCrypt） |
| 資料庫     | Microsoft SQL Server（`mssql-jdbc`，runtime scope）               |
| 前端       | 靜態 HTML / CSS / JavaScript，由 Spring Boot 從 `/pages/**` 提供  |
| 文件與匯出 | Apache POI 5.2.5（.xlsx）、瀏覽器列印預覽（PDF）                  |
| 郵件       | Spring Boot Mail + Gmail SMTP（忘記密碼驗證碼）                   |
| 建置       | Maven Wrapper（mvnw / mvnw.cmd）                                  |
| 測試       | JUnit 5、Mockito                                                  |
| 持續整合   | GitHub Actions、SQL Server 2022 容器（mcr.microsoft.com）          |

後端採標準分層結構：

```text
Controller（HTTP 接口、DTO 轉換）
  → Service（商業規則、交易邏輯）
  → Repository（JPA / JDBC / JdbcTemplate）
  → SQL Server（資料持久層）
```

API 回應與輸入資料透過 DTO 傳遞，避免直接以資料庫實體作為跨層契約。

## 前後端資料流

```text
瀏覽器（靜態 HTML/JS）
  → HTTP 請求，Authorization 標頭攜帶 JWT
  → JwtAuthenticationFilter（解析 JWT → AuthPrincipal）
  → SecurityConfig 路由層授權
  → @PreAuthorize 方法層授權（部分 Controller）
  → Controller（接收 DTO、呼叫 Service）
  → Service（商業邏輯、跨模組資料範圍驗證）
  → Repository（JPA / JDBC 查詢 SQL Server）
  → 回應 DTO → JSON 回傳瀏覽器
```

CORS 配置說明：

- `SecurityConfig` 全域 CORS 允許來源：`http://127.0.0.1:5500` 與 `http://localhost:5500`（VS Code Live Server）。
- `VehicleController` 與 `CustomerController` 各自帶有 `@CrossOrigin(origins = "*")`，對這兩個控制器的 CORS 行為產生覆蓋，允許任意來源的跨域請求。正式部署前應移除或限縮此設定。

## 開發環境需求

本機開發前請準備：

- JDK 21
- Microsoft SQL Server 2022 或相容版本（本機或 Docker 容器均可）
- SQL Server Management Studio 或其他 SQL 工具（建議）
- Git
- Windows 環境（PowerShell 或 cmd）

專案已包含 Maven Wrapper，不必另外安裝 Maven。

## 安裝與啟動步驟

### 1. 取得程式碼

**PowerShell 或 cmd：**

```powershell
git clone https://github.com/cindy99079-glitch/CarERP_V2.git
cd CarERP_V2
```

### 2. 編譯確認

**PowerShell（Windows）：**

```powershell
.\mvnw.cmd clean compile
```

**其他 Shell（Linux / macOS）：**

```bash
./mvnw clean compile
```

### 3. 建立並初始化資料庫

依序執行 [SQL Server 資料庫初始化順序](#sql-server-資料庫初始化順序) 所列腳本。

### 4. 設定環境變數並啟動

依 [環境變數設定範例](#環境變數設定範例) 建立 `.env.ps1` 或直接設定系統環境變數，然後依 [啟動與登入](#啟動與登入) 啟動應用程式。

## SQL Server 資料庫初始化順序

### 建議方式：完整 Demo 資料

請使用具備建立資料庫（`CREATE DATABASE`）權限的 SQL Server 帳號，在 SSMS 或 sqlcmd 中依序執行：

```text
1. database/dbo/000_rebuild_carerp_schema_v6.sql
2. database/dbo/001_full_demo_seed_v5.sql
```

- **腳本 1** 會刪除既有 `CarERP` 資料庫並重建，具有**破壞性**；請勿對含有正式資料的資料庫執行。執行後建立 33 張資料表與 10 個 View。
- **腳本 2** 在乾淨的 `CarERP` 資料庫中插入跨模組展示資料，含 5 位業務、80 位客戶、50 輛車、28 筆訂單、40 份文件、採購、帳務與儀表板資料，時間範圍涵蓋 2026-01 至 2026-07。腳本執行前會偵測資料表是否已有資料；若有資料則中止，避免重複插入。

### 分段 Seed

`database/dbo/` 保留分模組 Seed 與遷移腳本，供開發與除錯使用。除非正在驗證特定模組，否則不要在完整 Demo Seed 之後再執行分段 Seed，以免產生重複鍵值或資料狀態不一致。

## 環境變數設定範例

`application.properties` 的敏感欄位透過環境變數注入。本機開發時，可在根目錄建立**未被 Git 追蹤**的 `.env.ps1`（`.gitignore` 已排除此檔案）：

```powershell
# .env.ps1（僅供本機開發，不可提交至 Git）
$env:CARERP_JWT_SECRET        = "<至少 32 個字元的隨機密鑰>"
$env:CARERP_GMAIL_USERNAME    = "<你的 Gmail 帳號>"
$env:CARERP_GMAIL_APP_PASSWORD = "<Gmail 應用程式密碼>"
```

若需覆寫資料庫連線設定，可額外加入：

```powershell
$env:SPRING_DATASOURCE_URL      = "jdbc:sqlserver://localhost:1433;databaseName=CarERP;trustServerCertificate=true"
$env:SPRING_DATASOURCE_USERNAME = "sa"
$env:SPRING_DATASOURCE_PASSWORD = "<your-database-password>"
```

**注意事項：**

- 不得將正式資料庫密碼、JWT Secret、SMTP App Password 或其他憑證提交至 Git。
- `application.properties` 的 `spring.datasource.username` 預設為 `sa`；正式環境請使用最小權限的專用帳號。
- JWT Secret 必須至少 32 bytes；若使用本機回退預設值，系統不會阻止啟動，但正式環境絕對不可使用預設值。
- Gmail 郵件功能僅在忘記密碼流程使用。若不測試此功能，可在不設定 `CARERP_GMAIL_APP_PASSWORD` 的情況下直接以 Maven Wrapper 啟動（`run-local.ps1` 會驗證此變數是否已設定）。

## 啟動與登入

### 啟動 Spring Boot

**PowerShell（無郵件功能需求）：**

```powershell
.\mvnw.cmd spring-boot:run
```

**PowerShell（使用 `.env.ps1` 含郵件設定）：**

```powershell
.\run-local.ps1
```

**Windows cmd（包裝腳本）：**

```cmd
run-local.cmd
```

應用程式預設地址：

```text
http://localhost:8080/
```

前端登入頁面位於 `http://localhost:8080/pages/login/`。若使用 VS Code Live Server（port 5500）開啟前端頁面，後端 API 請求不需額外設定，SecurityConfig 的全域 CORS 已允許 `http://127.0.0.1:5500` 與 `http://localhost:5500`。

### Demo 帳號

完整 Demo Seed（`001_full_demo_seed_v5.sql`）建立下列測試帳號，密碼以 BCrypt 雜湊儲存於資料庫：

| 角色       | 帳號                   | 密碼（明文，僅供展示）  |
| ---------- | ---------------------- | ----------------------- |
| 系統管理員 | `admin`                | `admin123`              |
| 採購／帳務 | `procurement.demo`     | `acc123`                |
| 財務／帳務 | `finance.demo`         | `acc123`                |
| 業務人員   | `sales01` ～ `sales05` | `sales123`              |

這些帳號僅供本機開發、整合測試與專題展示使用。正式部署前必須移除或重設所有 Demo 帳號。

## API 路徑概覽

| 路徑前綴                                                   | 主要用途                                               | 授權角色                   |
| ---------------------------------------------------------- | ------------------------------------------------------ | -------------------------- |
| `POST /api/auth/login`                                     | 帳號密碼登入，回傳 JWT                                 | 公開                       |
| `POST /api/auth/quick-login`                               | 以現有 JWT 重新驗證並刷新                              | 公開                       |
| `POST /api/auth/change-password`                           | 修改密碼（需驗舊密碼）                                 | 已登入                     |
| `POST /api/auth/forgot-password/send-code`                 | 發送驗證碼至信箱                                       | 公開                       |
| `POST /api/auth/forgot-password/verify-code`               | 驗證碼確認                                             | 公開                       |
| `POST /api/auth/forgot-password`                           | 驗證碼通過後重設密碼                                   | 公開                       |
| `GET /api/dashboard`                                       | 角色化儀表板摘要（支援 `period` 參數）                 | 已登入                     |
| `GET /api/vehicles`                                        | 所有車輛清單                                           | ADMIN / SALES / ACCOUNTING |
| `GET /api/vehicles/for-sale`                               | 在售車輛清單                                           | ADMIN / SALES / ACCOUNTING |
| `GET /api/vehicles/sold`                                   | 已成交車輛清單                                         | ADMIN / SALES / ACCOUNTING |
| `GET /api/vehicles/status`                                 | 依狀態篩選車輛                                         | ADMIN / SALES / ACCOUNTING |
| `GET /api/vehicles/search-by-plate`                        | 依車牌查詢車輛                                         | ADMIN / SALES / ACCOUNTING |
| `GET /api/vehicles/{vehicleId}`                            | 車輛詳細資料                                           | ADMIN / SALES / ACCOUNTING |
| `POST /api/vehicles`                                       | 新增車輛（含圖片，multipart）                          | ADMIN / ACCOUNTING         |
| `PUT /api/vehicles/{vehicleId}`                            | 修改車輛（含圖片，multipart）                          | ADMIN / ACCOUNTING         |
| `PATCH /api/vehicles/{vehicleId}/status`                   | 單獨更新車輛狀態                                       | ADMIN / ACCOUNTING         |
| `DELETE /api/vehicles/{vehicleId}`                         | 刪除車輛（有依賴時拒絕）                               | ADMIN / ACCOUNTING         |
| `POST /api/vehicles/{vehicleId}/images`                    | 批次上傳車輛照片                                       | ADMIN / ACCOUNTING         |
| `DELETE /api/vehicles/{vehicleId}/images/{imageId}`        | 刪除指定車輛照片                                       | ADMIN / ACCOUNTING         |
| `GET /api/vehicles/{vehicleId}/maintenances/{id}`          | 取得單筆整備紀錄                                       | ADMIN / ACCOUNTING         |
| `POST /api/vehicles/{vehicleId}/maintenances`              | 新增整備紀錄                                           | ADMIN / ACCOUNTING         |
| `PUT /api/vehicles/{vehicleId}/maintenances/{id}`          | 修改整備紀錄                                           | ADMIN / ACCOUNTING         |
| `DELETE /api/vehicles/{vehicleId}/maintenances/{id}`       | 刪除整備紀錄                                           | ADMIN / ACCOUNTING         |
| `GET /api/customers/**`                                    | 客戶建檔、查詢、匯出與個資管理                         | ADMIN / SALES              |
| `GET /api/orders`                                          | 訂單清單                                               | 已登入                     |
| `GET /api/orders/{orderId}`                                | 訂單詳細資料                                           | 已登入                     |
| `POST /api/orders`                                         | 建立訂單                                               | 已登入                     |
| `PUT /api/orders/{orderId}`                                | 修改訂單                                               | 已登入                     |
| `DELETE /api/orders/{orderId}`                             | 刪除訂單                                               | 已登入                     |
| `GET /api/procurements`                                    | 採購摘要清單                                           | ADMIN / ACCOUNTING         |
| `GET /api/procurements/{id}`                               | 採購案件明細                                           | ADMIN / ACCOUNTING         |
| `GET /api/accounting/purchases`                            | 收車帳務清單                                           | ADMIN / ACCOUNTING         |
| `GET /api/accounting/purchases/{id}/entries`               | 收車帳務分錄                                           | ADMIN / ACCOUNTING         |
| `GET /api/accounting/sales`                                | 售車帳務清單                                           | ADMIN / ACCOUNTING         |
| `GET /api/accounting/sales/{id}/entries`                   | 售車帳務分錄                                           | ADMIN / ACCOUNTING         |
| `GET /api/documents/sales`                                 | 售車文件清單                                           | 已登入                     |
| `GET /api/documents/procurement`                           | 收車文件清單                                           | 已登入                     |
| `POST /api/documents/sales`                                | 建立售車文件                                           | 已登入                     |
| `POST /api/documents/procurement`                          | 建立收車文件                                           | 已登入                     |
| `POST /api/documents/upload`                               | 上傳文件檔案                                           | 已登入                     |
| `POST /api/documents/{id}/customer-sign`                   | 上傳客戶簽名                                           | 已登入                     |
| `POST /api/documents/{id}/sale-sign`                       | 上傳業務簽名                                           | 已登入                     |
| `GET /api/documents/{id}/customer-sign/image`              | 取得客戶簽名圖片                                       | 公開（僅依賴不可預測路徑，並非完整授權控制） |
| `GET /api/documents/{id}/sale-sign/image`                  | 取得業務簽名圖片                                       | 公開（僅依賴不可預測路徑，並非完整授權控制） |
| `GET /api/documents/{id}/file`                             | 取得合約文件（PDF／圖片）                              | 公開（僅依賴不可預測路徑，並非完整授權控制） |
| `POST /api/documents/{id}/authorize`                       | 文件授權操作                                           | 已登入                     |
| `DELETE /api/documents/{id}`                               | 刪除文件                                               | 已登入                     |
| `GET /api/users`                                           | 帳號清單                                               | ADMIN                      |
| `POST /api/users`                                          | 建立帳號                                               | ADMIN                      |
| `PUT /api/users/{userId}`                                  | 修改帳號                                               | ADMIN                      |
| `PATCH /api/users/{userId}/status`                         | 啟停用帳號                                             | ADMIN                      |
| `GET /api/sales/salespersons`                              | 業務人員清單                                           | ADMIN                      |
| `POST /api/sales/salespersons`                             | 建立業務人員                                           | ADMIN                      |
| `PUT /api/sales/salespersons/{id}`                         | 修改業務人員                                           | ADMIN                      |
| `GET /api/sales/salespersons/{id}/customers`               | 業務負責的客戶清單（SALES 限查自身）                   | ADMIN / SALES              |
| `GET /api/sales/salespersons/{id}/follow-ups`              | 追蹤排程清單（SALES 限查自身）                         | ADMIN / SALES              |
| `POST /api/sales/salespersons/{id}/follow-ups`             | 建立追蹤排程                                           | ADMIN / SALES              |
| `PUT/PATCH /api/sales/salespersons/{id}/follow-ups/{fid}`  | 修改、完成或取消追蹤排程                               | ADMIN / SALES              |
| `GET /api/sales/customer-assignments`                      | 客戶分配清單                                           | ADMIN                      |
| `POST /api/sales/customer-assignments`                     | 建立客戶分配                                           | ADMIN                      |
| `PUT /api/sales/customer-assignments/{id}/reassign`        | 重新分配客戶                                           | ADMIN                      |
| `GET /api/sales/opportunities`                             | 銷售商機清單                                           | ADMIN / SALES              |
| `PATCH /api/sales/opportunities/{id}/stage`                | 推進銷售階段（SALES 限操作自身商機）                   | ADMIN / SALES              |
| `GET /api/sales/activities`                                | 銷售活動清單                                           | ADMIN / SALES              |
| `GET /api/sales/performance-summary`                       | 業務績效摘要                                           | ADMIN / SALES              |
| `GET /api/sales/me`                                        | 目前登入業務人員的個人資料                             | SALES                      |
| `GET /api/test/admin`                                      | 驗證 ADMIN 角色授權（開發用端點）                      | ADMIN                      |
| `GET /api/test/accounting`                                 | 驗證 ACCOUNTING 授權（開發用端點）                     | ADMIN / ACCOUNTING         |
| `GET /api/test/sales`                                      | 驗證 SALES 授權（開發用端點）                          | ADMIN / SALES              |

受保護 API 必須提供有效 JWT。詳細請求欄位與狀態規則以 Controller、DTO 與 Service 實作為準。

## 專案目錄結構

```text
CarERP_V2/
├─ .github/
│  └─ workflows/
│     └─ ci.yml                          # GitHub Actions CI 工作流程
├─ database/
│  └─ dbo/
│     ├─ 000_rebuild_carerp_schema_v6.sql  # 完整 DDL（33 張資料表、10 個 View）
│     ├─ 001_full_demo_seed_v5.sql         # 完整跨模組 Demo Seed（建議使用）
│     ├─ 001_full_demo_seed_v1～v4.sql     # 舊版 Seed（歷史紀錄，不建議使用）
│     ├─ 010_sales_demo_seed.sql           # 分模組 Seed（銷售）
│     ├─ 012_local_auth_demo_seed.sql      # 分模組 Seed（登入帳號）
│     ├─ 015_vehicle_procurement_accounting_demo_seed_v6.sql
│     ├─ 020_dashboard_demo_seed_v1.sql
│     ├─ 021～024_*.sql                    # 個別遷移腳本
│     ├─ accounting/                       # 帳務相關 DDL 腳本
│     ├─ procurement/                      # 採購相關 DDL 腳本
│     ├─ sales/                            # 銷售相關 DDL 腳本（tables/views/dictionaries）
│     └─ Tables/                           # 早期個別資料表腳本（歷史紀錄）
├─ src/
│  ├─ main/
│  │  ├─ java/com/example/termproject/
│  │  │  ├─ config/     # SecurityConfig、JwtAuthenticationFilter、CorsConfig、PasswordConfig
│  │  │  ├─ controller/ # REST API 控制器
│  │  │  ├─ dto/        # API 請求與回應 DTO
│  │  │  ├─ entity/     # JPA 實體
│  │  │  ├─ exception/  # 自訂例外
│  │  │  ├─ handler/    # 全域例外處理器（GlobalExceptionHandler）
│  │  │  ├─ repo/       # JPA Repository、JDBC Repository 與查詢介面（含 projection）
│  │  │  ├─ service/    # 商業規則與交易邏輯
│  │  │  └─ TermprojectApplication.java
│  │  └─ resources/
│  │     ├─ static/
│  │     │  ├─ pages/          # 前端頁面模組
│  │     │  │  ├─ dashboard/
│  │     │  │  ├─ vehicle-management/
│  │     │  │  ├─ vehicle-registry/
│  │     │  │  ├─ customer-management/
│  │     │  │  ├─ sales-center/
│  │     │  │  ├─ order-management/
│  │     │  │  ├─ accounting-management/
│  │     │  │  ├─ document-management/
│  │     │  │  ├─ user-management/
│  │     │  │  └─ login/
│  │     │  ├─ assets/         # 共用靜態資源（圖片、字型等）
│  │     │  ├─ browser-test/   # 瀏覽器端回歸測試腳本與報告
│  │     │  ├─ docs/           # 靜態文件（銷售欄位資料字典等）
│  │     │  ├─ scripts/        # 資料修復與驗證用 .mjs 腳本
│  │     │  └─ index.html      # 應用程式進入點
│  │     └─ application.properties
│  └─ test/
│     └─ java/com/example/termproject/
│        ├─ TermprojectApplicationTests.java
│        └─ service/
│           ├─ AuthPasswordPolicyTest.java
│           ├─ DashboardServiceTest.java
│           ├─ SalesDateRangeTest.java
│           ├─ FollowUpDateRangeTest.java
│           ├─ FollowUpStageUpdateTest.java
│           └─ SalesOpportunityStagePolicyTest.java
├─ mvnw                  # Maven Wrapper（Linux / macOS）
├─ mvnw.cmd              # Maven Wrapper（Windows）
├─ run-local.ps1         # Windows PowerShell 本機啟動腳本（載入 .env.ps1）
├─ run-local.cmd         # Windows cmd 包裝腳本（呼叫 run-local.ps1）
└─ pom.xml
```

## 測試方式

### 本機執行測試

**PowerShell（Windows）：**

```powershell
.\mvnw.cmd clean compile        # 編譯確認
.\mvnw.cmd test                 # 執行所有自動化測試
.\mvnw.cmd package -DskipTests  # 封裝為 JAR（略過測試）
```

**其他 Shell（Linux / macOS）：**

```bash
./mvnw clean compile
./mvnw test
./mvnw package -DskipTests
```

### 測試涵蓋範圍

目前共有 7 個測試類別，測試型態分為 **1 個 Spring Boot Context 載入測試**與**6 個 Mockito / 純邏輯單元測試**。它們並非全部都是 Mockito 純 unit test：

| 測試類別                            | 類型                                  | 驗證內容 |
| ----------------------------------- | ------------------------------------- | -------- |
| `TermprojectApplicationTests`       | Spring Boot 整合／smoke test          | 以 `@SpringBootTest` 啟動完整 Application Context，初始化 Security、Repository、JPA 與 DataSource，確認應用程式能成功啟動 |
| `AuthPasswordPolicyTest`            | 單元測試                              | 密碼僅限英文字母與數字；含非 ASCII 字元或特殊符號時拒絕 |
| `DashboardServiceTest`              | Mockito 單元測試                      | 儀表板服務依請求月份正確計算各項指標 |
| `SalesDateRangeTest`                | 單元測試                              | 月份字串與明確日期區間解析邏輯 |
| `FollowUpDateRangeTest`             | 單元測試                              | 追蹤排程日期區間邊界行為 |
| `FollowUpStageUpdateTest`           | Mockito 單元測試                      | 完成追蹤時依結果自動推進（或不推進）銷售漏斗階段 |
| `SalesOpportunityStagePolicyTest`   | Mockito 單元測試                      | 銷售漏斗政策：只能往前一階、不可跳階、不可倒退、後兩階段不可手動設定 |

依目前實際程式碼與測試啟動紀錄：

- `TermprojectApplicationTests` 標註 `@SpringBootTest`，會載入完整 Spring Context。
- `application.properties` 預設資料來源為 SQL Server（`spring.datasource.driver-class-name=com.microsoft.sqlserver.jdbc.SQLServerDriver`）。
- 實際執行 `mvn test` 時，可看到 `HikariPool-1 - Starting...`、`Added connection`、`Hibernate ORM core version ...` 與 `Database JDBC URL ... databaseName=CarERP` 等訊息，表示此測試會建立資料庫連線，而非純 Mockito 單元測試。

因此，本專案的自動化測試**不是完全不依賴資料庫**；至少 `TermprojectApplicationTests` 需要可用的 SQL Server 連線，才能完成 Context 載入。

合併前仍應執行角色權限與主要跨模組流程的人工驗收。

## GitHub Actions CI 說明

工作流程定義於 `.github/workflows/ci.yml`，觸發條件：

- 推送至 `master`、`feature/**`、`fix/**` 分支
- 對 `master` 分支建立 Pull Request

| Job 名稱       | 執行環境      | 主要步驟                                                              |
| -------------- | ------------- | --------------------------------------------------------------------- |
| Compile Check  | ubuntu-latest | checkout → 設定 Java 21 (Temurin) → `mvnw clean compile`             |
| Test Check     | ubuntu-latest | checkout → 設定 Java 21 → 啟動 SQL Server 2022 容器 → 等待就緒 → `mvnw test` |
| Package Check  | ubuntu-latest | checkout → 設定 Java 21 → `mvnw package -DskipTests`                 |

**Test Check 補充說明：**  
CI 的 Test job 會先啟動 SQL Server 2022 容器，並將 `SPRING_DATASOURCE_URL` 覆寫為 `jdbc:sqlserver://localhost:1433;databaseName=master;encrypt=true;trustServerCertificate=true`。這樣做的原因不是為了執行資料庫整合測試案例，而是因為 `TermprojectApplicationTests` 使用 `@SpringBootTest` 啟動完整 Spring Context，過程中會建立 `DataSource`、啟動 Hikari 連線池並初始化 JPA / Hibernate，因此必須要有一個可成功連線的 SQL Server 實例。

換言之：

- **需要 SQL Server**：是因為 Spring Context 載入測試會實際建立資料庫連線。
- **不需要 CarERP Schema / Demo Seed**：因為目前沒有 Repository CRUD 驗證或依賴既有資料內容的測試案例；CI 只要能連到 SQL Server 的 `master` 資料庫即可讓 Context 測試通過。
- **其餘 6 個測試**：仍是以 Mockito 或純邏輯為主的單元測試。

三項 Job 全部通過，代表該提交具備「可編譯、現有自動化測試通過、可封裝為 JAR」的基本條件；**不代表** UI 功能、完整商業情境、安全性或正式部署均已驗證完成。

## 安全注意事項

- **環境變數與機密**：正式環境必須使用外部化設定（Vault、平台密鑰管理），不得沿用 `application.properties` 的本機回退預設值。
- **Demo 帳號**：Demo Seed 建立的帳號（admin、procurement.demo、finance.demo、sales01～05）僅供開發展示；正式部署前必須全部移除或重設密碼。
- **開發用測試端點**：`/api/test/admin`、`/api/test/accounting`、`/api/test/sales`（`AuthTestController`）為開發期驗證用端點；正式部署前應移除或加以保護。
- **Schema DDL 腳本**：`000_rebuild_carerp_schema_v6.sql` 在執行時強制刪除既有 `CarERP` 資料庫，**只適合開發或可重建的環境**，嚴禁對含有正式資料的資料庫執行。
- **CORS 設定**：`SecurityConfig` 全域 CORS 限制 Live Server 來源；`VehicleController` 與 `CustomerController` 帶有 `@CrossOrigin(origins = "*")` 覆蓋此限制，使這兩個控制器允許任意來源的跨域請求。正式部署前應移除此設定，並在 SecurityConfig 明確列出允許的部署網域。
- **文件與簽名圖片**：相關端點目前公開，僅依賴不可預測路徑避免被直接猜測，這並非完整授權控制。正式部署應評估加入登入驗證、到期簽章 URL、存取稽核或其他更明確的授權機制。
- **HTTPS**：本機開發使用 HTTP；正式部署必須啟用 HTTPS 並配置有效 TLS 憑證。
- **個資保存**：客戶個人資料需依相關法規評估存取稽核、資料保存期限與刪除政策。

## 目前限制與未來擴充方向

### 目前已知限制

- **多餘的 MySQL 連線驅動**：`pom.xml` 同時宣告 `mysql-connector-j`（runtime scope），但 `application.properties` 僅設定 SQL Server，MySQL driver 為未使用的殘留依賴，可移除。
- **部分控制器的 `@CrossOrigin(origins = "*")`**：`VehicleController` 與 `CustomerController` 覆蓋全域 CORS 設定，正式部署存在安全風險（詳見安全注意事項）。
- **採購與帳務為唯讀查詢**：`/api/procurements` 與 `/api/accounting` 目前只有 GET 端點，資料由 Seed 腳本建立；新增與修改功能尚未實作。
- **文件儲存為本地路徑**：上傳的文件與簽名圖片儲存於應用程式伺服器的本地檔案系統，不支援分散式或雲端儲存；重新部署時需手動遷移檔案。
- **整合測試覆蓋仍有限**：目前雖有 `@SpringBootTest` 的 Context 載入測試，但缺乏針對角色權限、主要 API、資料庫交易與端對端流程的完整整合測試。
- **前端靜態資源無版本雜湊**：靜態資源不帶版本後綴，更新後可能受瀏覽器快取影響。

### 未來可擴充方向

- 補充採購與帳務的新增、修改端點。
- 引入雲端物件儲存（如 Azure Blob Storage）取代本地文件路徑。
- 補充端對端整合測試與 API 契約文件（OpenAPI）。
- 移除 `mysql-connector-j` 多餘依賴。
- 移除或限縮 `@CrossOrigin(origins = "*")` 設定，統一由 SecurityConfig 管理 CORS。
- 移除或保護 `AuthTestController` 的開發用端點。
- 引入資料庫版本遷移工具（如 Flyway）管理 Schema 演進。
- 補充日誌監控、稽核紀錄與備份還原機制。