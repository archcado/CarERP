# 智富車庫 ERP｜開發環境登入帳號

> 僅供本機開發、整合測試與專題展示使用。  
> 本文件刻意保存 Demo 帳號的明文密碼，方便開發人員登入測試。  
> 正式環境不得沿用下列帳號、密碼或密碼雜湊。

## 帳號清單

| 帳號 | 明文密碼 | 角色代碼 | 對應人員 | 職位 |
|---|---|---|---|---|
| `admin` | `admin123` | `ADMIN` | 系統管理員 | 系統管理員 |
| `procurement.demo` | `acc123` | `ACCOUNTING` | 林志豪 | 採購專員 |
| `finance.demo` | `acc123` | `ACCOUNTING` | 陳雅雯 | 財務專員 |
| `sales01` | `sales123` | `SALES` | 王大明 | 銷售顧問 |
| `sales02` | `sales123` | `SALES` | 李佳穎 | 銷售顧問 |
| `sales03` | `sales123` | `SALES` | 陳建宏 | 銷售顧問 |
| `sales04` | `sales123` | `SALES` | 林雅婷 | 銷售顧問 |
| `sales05` | `sales123` | `SALES` | 張家豪 | 銷售顧問 |

## 資料庫說明

資料庫 `dbo.user_accounts.password` 儲存的是 BCrypt 雜湊值，不會保存明文密碼。

本文件中的明文密碼必須與以下 Seed 保持一致：

```text
database/dbo/012_local_auth_demo_seed.sql
```

若修改 Demo 密碼，必須同步更新：

1. 本文件中的明文密碼。
2. `012_local_auth_demo_seed.sql` 中對應的 BCrypt 雜湊。
3. 前端登入頁或 Auth API 測試資料。

## Seed 執行順序

```text
1. database/dbo/000_rebuild_carerp_schema_v5.sql
2. database/dbo/010_sales_demo_seed.sql
3. database/dbo/012_local_auth_demo_seed.sql
4. database/dbo/015_vehicle_demo_seed.sql
5. database/dbo/020_procurement_accounting_demo_seed.sql
```

## 開發注意事項

- 僅限本機或封閉測試環境使用。
- 不得將這些密碼用於正式資料庫。
- 不得將正式環境密碼寫入此文件。
- 正式部署前應移除 Demo 帳號，或改用環境變數與安全的帳號初始化流程。
- 目前登入是否真正驗證 `dbo.user_accounts`，仍取決於後端 Auth API 與前端登入頁是否完成串接。
