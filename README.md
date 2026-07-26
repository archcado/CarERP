# 智富車庫 CarERP

[![CarERP CI](https://github.com/cindy99079-glitch/CarERP_V2/actions/workflows/ci.yml/badge.svg)](https://github.com/cindy99079-glitch/CarERP_V2/actions/workflows/ci.yml)

智富車庫 CarERP 是一套以二手車經銷商內部作業為情境的 ERP／Dealer Management System。系統以車輛與客戶主檔為核心，整合收車、整備、銷售、訂單、文件與帳務流程，讓跨部門資料能在一致的權限與狀態規則下流轉。

本專案用於大專專題成果展示與系統整合實作。

## 目錄

- [系統定位](#系統定位)
- [核心模組](#核心模組)
- [前端設計特色](#前端設計特色)
- [關鍵商業流程](#關鍵商業流程)
- [角色與權限](#角色與權限)
- [系統架構](#系統架構)
- [技術棧](#技術棧)
- [API 模組概覽](#api-模組概覽)
- [專案目錄](#專案目錄)
- [開發環境](#開發環境)
- [資料庫初始化](#資料庫初始化)
- [啟動方式](#啟動方式)
- [測試與持續整合](#測試與持續整合)
- [部署與安全原則](#部署與安全原則)

## 系統定位

二手車經銷商的日常作業涵蓋收車、整備、庫存、客戶跟進、訂單、文件與帳務。若各部門分別以試算表、紙本或獨立工具維護資料，容易產生狀態不一致、重複輸入及責任歸屬不清等問題。

CarERP 以統一資料庫與角色化工作流程處理下列需求：

- **車輛狀態追蹤**：保留車籍、照片、車況與整備紀錄，串接收車至成交流程。
- **客戶與銷售管理**：整合客戶分配、追蹤排程、銷售漏斗與業務績效。
- **跨模組資料一致性**：訂單、文件、採購與帳務共用車輛及客戶主檔。
- **角色權限控管**：前端依角色呈現功能，後端同時驗證路由權限與資料範圍。
- **管理資訊彙整**：依角色提供庫存、銷售、訂單與帳務指標。

## 核心模組

| 模組 | 主要功能 |
| --- | --- |
| 儀表板 | 依登入角色提供車況、待辦、訂單、銷售與帳務摘要 |
| 車籍與車輛管理 | 車籍建檔、照片管理、車況流轉、整備紀錄及資料查詢 |
| 客戶管理 | 客戶建檔、條件查詢、個資欄位管理與資料匯出 |
| 業務中心 | 客戶分配、個人工作台、追蹤活動、銷售漏斗與績效摘要 |
| 訂單管理 | 訂單建立、查詢、修改、狀態管理與列印預覽 |
| 採購管理 | 車源、收車成本與採購案件查詢 |
| 帳務管理 | 收車及售車帳務、成本、毛利與分錄明細 |
| 文件管理 | 收售車文件、檔案上傳、簽名與授權流程 |
| 帳號管理 | 帳號建立、角色指派、啟停用與密碼管理 |

## 前端設計特色

CarERP 不僅提供二手車 ERP 所需的資料管理功能，也將汽車產業識別、狀態視覺化與任務流程納入介面設計。相較於常見以灰白表格與功能選單為主的管理後台，本系統以暖白、深棕與低飽和金色建立主要視覺層次，在維持企業系統資訊密度的同時，形成符合二手車產業定位的介面風格。

### 產業化視覺語言

系統以暖白色作為主要工作區背景，搭配深棕色導覽區、白色資訊卡與金色強調元素，使導覽、內容與操作焦點具備清楚的層級關係。

| 視覺層級 | 代表色 | 主要用途 |
| --- | --- | --- |
| 工作區背景 | `#FFF8F5` | 頁面底色與主要操作空間 |
| 資訊卡片 | `#FFFFFF` | KPI、表格、表單與彈窗 |
| 導覽與主操作 | `#140804`、`#271812` | Sidebar、Topbar 與主要按鈕 |
| 強調元素 | `#D4A44A`、`#E8C176` | 操作焦點、互動回饋與重點資訊 |
| 成功狀態 | `#2F6B48` | 完成、啟用與正向結果 |
| 警示狀態 | `#A86B00` | 待處理、逾期與注意事項 |
| 異常狀態 | `#A24A4A` | 取消、錯誤與高風險操作 |

色彩不只用於裝飾，也承擔資訊分類與狀態辨識功能，協助使用者從表格、徽章與提示訊息快速掌握資料狀態。

### 一致的跨模組操作語言

系統以共用版面與元件規則統一不同模組的操作方式，包括：

- Sidebar 與 Topbar 導覽架構
- KPI 摘要卡與統計區塊
- 資料表、搜尋器與條件篩選器
- 主要、次要及高風險操作按鈕
- 狀態徽章、提示訊息與空資料畫面
- 表單、彈窗及資料檢視面板

使用者在車輛、客戶、業務、訂單、帳務與文件模組之間切換時，可沿用相同的資訊閱讀與操作模式，降低跨模組學習與操作成本。

### 狀態與流程視覺化

CarERP 將 ERP 中較抽象的狀態與流程轉化為可辨識的介面元素：

- 以狀態徽章區分車況、客戶階段、訂單與文件狀態。
- 以銷售漏斗呈現客戶從分配、追蹤到進入訂單程序的推進過程。
- 以行事曆與狀態圖例呈現業務追蹤、逾期及完成事項。
- 以 KPI、圖表與摘要卡呈現車輛、訂單及角色工作重點。
- 以摘要與明細並列的方式呈現採購、成本、售價及毛利資訊。

介面因此不只是資料輸入入口，也支援使用者判讀目前進度、待辦事項與後續操作。

### 任務導向的資訊架構

各模組依實際工作情境配置資訊，而非套用單一頁面模板：

- **儀表板**：整合 KPI、車輛狀態、訂單概況與角色化工作資訊。
- **車輛管理**：結合多條件篩選、車況標記、價格摘要與整備紀錄。
- **客戶與業務中心**：整合客戶分配、銷售漏斗、追蹤事項與行事曆。
- **訂單與文件管理**：提供狀態查詢、資料檢視與 A4 合約預覽。
- **採購與帳務管理**：採用摘要、明細與金額欄位並列的財務資訊結構。
- **帳號管理**：以角色、啟用狀態與操作權限支援帳號維護。

### 明確的操作回饋

前端針對資料載入、查無資料、操作成功與執行失敗等情境提供對應狀態，避免使用者只能從畫面是否變動判斷結果。業務相關頁面另設有響應式規則，以維持 KPI、表格、漏斗及行事曆在不同畫面寬度下的可讀性。

## 關鍵商業流程

### 車輛生命週期

```text
車籍建立
  → 收車與採購
  → 整備及車況紀錄
  → 庫存管理
  → 建立銷售訂單
  → 文件簽署
  → 成交與帳務入帳
```

車輛主檔是採購、訂單、文件與帳務模組的共同關聯基礎。各模組不重複建立車輛資料，而是依同一車輛識別碼讀取對應狀態與明細。

### 客戶與銷售流程

```text
客戶建檔
  → 管理員分配業務
  → 業務建立追蹤事項
  → 逐階段推進銷售商機
  → 建立並關聯訂單
  → 文件與帳務流程接續處理
```

銷售漏斗採六階段管理：

| 代碼 | 階段 | 推進方式 |
| --- | --- | --- |
| `assignedCustomer` | 已分配客戶 | 業務流程起點 |
| `requirementConfirmed` | 需求已確認 | 業務推進 |
| `storeExperienceCompleted` | 已到店體驗 | 業務推進 |
| `quotationSent` | 報價已送出 | 業務推進 |
| `contractSigned` | 合約已簽署 | 由訂單或文件流程控制 |
| `dealCompleted` | 交易已完成 | 由成交流程控制 |

業務人員每次只能推進一個階段，不可跳階或倒退；合約與成交終態不由業務直接指定，避免銷售進度與訂單事實不一致。

### 訂單、文件與帳務連動

訂單建立後，系統沿用既有客戶、車輛與業務資料，接續文件及帳務作業。此設計讓售價、成本、訂金、文件與成交狀態可追溯至同一筆交易，降低跨部門重複輸入與狀態落差。

## 角色與權限

系統使用 Spring Security、JWT 與方法層授權實作 RBAC。受保護 API 必須在請求標頭提供有效 Token：

```http
Authorization: Bearer <token>
```

| 角色代碼 | 主要權限範圍 |
| --- | --- |
| `ADMIN` | 帳號與業務人員管理、客戶分配、跨模組查詢及管理操作 |
| `SALES` | 自身負責的客戶、追蹤活動、銷售商機、訂單及允許的車輛查詢 |
| `ACCOUNTING` | 採購、帳務、文件及允許的車輛查詢與管理操作 |

權限控制分為兩層：

1. `SecurityConfig` 與方法層註解限制角色可存取的 API。
2. Controller／Service 驗證資料範圍，例如業務人員只能操作自己負責的客戶與商機。

前端選單隱藏僅用於改善操作體驗，不取代後端授權。

## 系統架構

```text
Browser
  → Static HTML / CSS / JavaScript
  → REST API + JWT
  → Security Filter Chain
  → Controller
  → Service
  → Repository
  → Microsoft SQL Server
```

後端採分層架構：

- **Controller**：處理 HTTP 請求、輸入驗證與 DTO 轉換。
- **Service**：執行商業規則、權限範圍檢查與跨模組流程。
- **Repository**：透過 JPA、JDBC 或 `JdbcTemplate` 存取資料。
- **DTO**：定義 API 輸入與輸出契約，避免直接暴露資料庫實體。

## 技術棧

| 類別 | 技術 |
| --- | --- |
| 後端 | Java 21、Spring Boot 4.1.0、Spring MVC |
| 驗證與授權 | Spring Security、JJWT、BCrypt |
| 資料存取 | Spring Data JPA、Spring Data JDBC、JdbcTemplate |
| 資料庫 | Microsoft SQL Server |
| 前端 | HTML、CSS、JavaScript |
| 文件與匯出 | Apache POI、瀏覽器列印預覽 |
| 郵件 | Spring Boot Mail、Gmail SMTP |
| 建置與測試 | Maven Wrapper、JUnit 5、Mockito |
| 持續整合 | GitHub Actions、SQL Server 2022 Container |

## API 模組概覽

| 路徑範圍 | 用途 |
| --- | --- |
| `/api/auth` | 登入、身分驗證與密碼流程 |
| `/api/vehicles` | 車籍、車況、照片與整備紀錄 |
| `/api/customers` | 客戶主檔、查詢與匯出 |
| `/api/sales` | 業務人員、客戶分配、工作台、追蹤與銷售漏斗 |
| `/api/orders` | 訂單建立、查詢與狀態管理 |
| `/api/procurements` | 採購案件與收車資料 |
| `/api/accounting` | 收車、售車帳務與毛利資訊 |
| `/api/documents` | 文件、簽名與授權流程 |
| `/api/dashboard` | 角色化 KPI 與統計資料 |
| `/api/users` | 帳號、角色與啟停用管理 |

實際請求欄位、回應格式與授權條件以 Controller、DTO、Service 及測試程式為準。

## 專案目錄

```text
CarERP_V2/
├─ .github/
│  └─ workflows/              # GitHub Actions
├─ database/
│  └─ dbo/
│     ├─ 000_rebuild_carerp_schema_v6.sql
│     ├─ 001_full_demo_seed_v5.sql
│     ├─ sales/               # 業務模組資料庫腳本
│     ├─ accounting/          # 帳務模組資料庫腳本
│     └─ procurement/         # 採購模組資料庫腳本
├─ src/
│  ├─ main/
│  │  ├─ java/com/example/termproject/
│  │  │  ├─ config/           # Security 與共用設定
│  │  │  ├─ controller/       # REST API
│  │  │  ├─ dto/              # 請求與回應模型
│  │  │  ├─ entity/           # JPA 實體
│  │  │  ├─ repo/             # 資料存取
│  │  │  └─ service/          # 商業邏輯
│  │  └─ resources/
│  │     ├─ static/           # 前端頁面與靜態資源
│  │     └─ application.properties
│  └─ test/                   # 自動化測試
├─ mvnw
├─ mvnw.cmd
├─ run-local.ps1
├─ run-local.cmd
└─ pom.xml
```

## 開發環境

本機開發需準備：

- JDK 21
- Microsoft SQL Server 2022 或相容版本
- SQL Server Management Studio 或其他 SQL 工具
- Git

專案已包含 Maven Wrapper，不需另外安裝 Maven。

### 取得程式碼

```powershell
git clone https://github.com/cindy99079-glitch/CarERP_V2.git
cd CarERP_V2
```

### 編譯確認

Windows：

```powershell
.\mvnw.cmd clean compile
```

Linux／macOS：

```bash
./mvnw clean compile
```

## 資料庫初始化

開發或展示環境可依序執行：

```text
1. database/dbo/000_rebuild_carerp_schema_v6.sql
2. database/dbo/001_full_demo_seed_v5.sql
```

> `000_rebuild_carerp_schema_v6.sql` 會刪除並重建 `CarERP` 資料庫。僅可用於允許重建的開發或展示環境，執行前必須確認資料可被清除。

完整 Demo Seed 用於建立跨模組展示資料。`database/dbo/` 內其他分模組 Seed 與遷移腳本主要供開發、除錯及特定情境驗證使用；除非已確認相依關係，否則不應在完整 Seed 後重複執行。

## 啟動方式

### 設定環境變數

敏感設定不得提交至 Git。本機可在專案根目錄建立已被 `.gitignore` 排除的 `.env.ps1`：

```powershell
$env:CARERP_JWT_SECRET          = "<至少 32 個字元的隨機密鑰>"
$env:CARERP_GMAIL_USERNAME      = "<Gmail 帳號>"
$env:CARERP_GMAIL_APP_PASSWORD  = "<Gmail 應用程式密碼>"

$env:SPRING_DATASOURCE_URL      = "jdbc:sqlserver://localhost:1433;databaseName=CarERP;trustServerCertificate=true"
$env:SPRING_DATASOURCE_USERNAME = "<database-user>"
$env:SPRING_DATASOURCE_PASSWORD = "<database-password>"
```

### 啟動應用程式

Windows PowerShell：

```powershell
.\run-local.ps1
```

或使用 Maven Wrapper：

```powershell
.\mvnw.cmd spring-boot:run
```

Linux／macOS：

```bash
./mvnw spring-boot:run
```

啟動後開啟：

```text
http://localhost:8080/
```

展示帳號請向專案成員取得。任何共享或部署環境均不得沿用公開、共用或預設密碼。

## 測試與持續整合

### 本機測試

Windows：

```powershell
.\mvnw.cmd clean compile
.\mvnw.cmd test
.\mvnw.cmd package -DskipTests
```

Linux／macOS：

```bash
./mvnw clean compile
./mvnw test
./mvnw package -DskipTests
```

現有自動化測試涵蓋 Spring Context 載入、密碼政策、儀表板計算、日期區間、追蹤事項與銷售階段規則。Context 測試需要可連線的 SQL Server；測試前請確認資料庫連線設定有效。

GitHub Actions 會執行：

1. Compile Check
2. Test Check
3. Package Check

CI 通過代表提交可編譯、現有自動化測試通過且可封裝為 JAR；主要角色權限與跨模組流程仍應在合併或部署前進行人工驗收。

## 部署與安全原則

- 機密資料應透過環境變數或部署平台的密鑰管理機制注入。
- 正式或共享環境應使用 HTTPS，並設定明確的 CORS 允許來源。
- Seed 建立的預設帳號與密碼不得直接用於共享或正式環境。
- 客戶個資、文件與簽名資料應套用最小權限、存取稽核及適當的保存政策。
- 資料庫結構更新應使用經審核的增量腳本，部署前先備份並驗證版本相容性。
- 完整重建腳本不得用於含有需保留資料的環境。

---

CarERP 以二手車經銷商的實際作業流程為主軸，透過產業化介面、統一資料主檔、角色權限及跨模組狀態連動，呈現從收車、整備、客戶跟進、訂單建立到文件與帳務管理的完整 ERP 流程。
