-- 使用 sqlcmd mode 執行；路徑以本檔所在 deployment 資料夾為基準。
:ON ERROR EXIT
:r ..\seed\demo\190_seed_demo_salespersons_v3.sql
:r ..\modules\shared\customers\100_create_customer_dictionaries.sql
:r ..\modules\shared\customers\110_create_customers.sql
:r ..\modules\sales\dictionaries\120_create_sales_dictionaries.sql
:r ..\modules\sales\tables\130_create_customer_assignments.sql
:r ..\modules\sales\tables\140_create_sales_opportunities.sql
:r ..\modules\sales\tables\150_create_sales_activities.sql
:r ..\modules\sales\tables\160_create_customer_follow_ups.sql
:r ..\seed\demo\200_seed_sales_dictionaries.sql
:r ..\seed\demo\210_seed_customers.sql
:r ..\seed\demo\220_seed_customer_assignments.sql
:r ..\seed\demo\230_seed_sales_opportunities.sql
:r ..\seed\demo\240_seed_sales_activities.sql
:r ..\seed\demo\250_seed_customer_follow_ups.sql
