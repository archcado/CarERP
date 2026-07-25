# 智富車庫 ERP

\[!\[CarERP CI](https://github.com/cindy99079-glitch/CarERP\_V2/actions/workflows/ci.yml/badge.svg)](https://github.com/cindy99079-glitch/CarERP\_V2/actions/workflows/ci.yml)



\## 持續整合



本專案使用 GitHub Actions 執行以下自動化驗證：



\- Compile Check：檢查 Spring Boot 專案能否成功編譯。

\- Test Check：建立臨時 SQL Server 並執行 Maven 自動化測試。

\- Package Check：檢查專案能否成功封裝為 JAR。



\### 本機驗證



```powershell

.\\mvnw.cmd clean compile

.\\mvnw.cmd test

.\\mvnw.cmd package -DskipTests



