-- 智富車庫 ERP v3
-- 依現有前端頁面與互動欄位反向整理的 MySQL 8.0 資料結構
-- 僅新增建庫檔，不修改任何既有前端程式碼

CREATE DATABASE IF NOT EXISTS zf_garage_erp_v3
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE zf_garage_erp_v3;

SET NAMES utf8mb4;

CREATE TABLE roles (
  role_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  role_code VARCHAR(50) NOT NULL,
  role_name VARCHAR(50) NOT NULL,
  PRIMARY KEY (role_id),
  UNIQUE KEY uk_roles_code (role_code),
  UNIQUE KEY uk_roles_name (role_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE payment_methods (
  payment_method_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  method_code VARCHAR(50) NOT NULL,
  method_name VARCHAR(50) NOT NULL,
  PRIMARY KEY (payment_method_id),
  UNIQUE KEY uk_payment_methods_code (method_code),
  UNIQUE KEY uk_payment_methods_name (method_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE customer_sources (
  source_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  source_name VARCHAR(100) NOT NULL,
  PRIMARY KEY (source_id),
  UNIQUE KEY uk_customer_sources_name (source_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE customer_stages (
  stage_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  stage_code VARCHAR(50) NOT NULL,
  stage_name VARCHAR(50) NOT NULL,
  sort_order INT NOT NULL,
  PRIMARY KEY (stage_id),
  UNIQUE KEY uk_customer_stages_code (stage_code),
  UNIQUE KEY uk_customer_stages_name (stage_name),
  UNIQUE KEY uk_customer_stages_sort (sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE vehicle_inventory_statuses (
  inventory_status_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  status_code VARCHAR(50) NOT NULL,
  status_name VARCHAR(50) NOT NULL,
  PRIMARY KEY (inventory_status_id),
  UNIQUE KEY uk_vehicle_inventory_statuses_code (status_code),
  UNIQUE KEY uk_vehicle_inventory_statuses_name (status_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE certification_statuses (
  certification_status_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  status_code VARCHAR(50) NOT NULL,
  status_name VARCHAR(50) NOT NULL,
  PRIMARY KEY (certification_status_id),
  UNIQUE KEY uk_certification_statuses_code (status_code),
  UNIQUE KEY uk_certification_statuses_name (status_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE reconditioning_statuses (
  reconditioning_status_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  status_code VARCHAR(50) NOT NULL,
  status_name VARCHAR(50) NOT NULL,
  PRIMARY KEY (reconditioning_status_id),
  UNIQUE KEY uk_reconditioning_statuses_code (status_code),
  UNIQUE KEY uk_reconditioning_statuses_name (status_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE employees (
  employee_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  employee_no VARCHAR(30) NOT NULL,
  full_name VARCHAR(100) NOT NULL,
  national_id VARCHAR(20) NULL,
  birth_date DATE NULL,
  mobile_phone VARCHAR(30) NULL,
  email VARCHAR(255) NULL,
  employment_status VARCHAR(30) NULL,
  hire_date DATE NULL,
  leave_date DATE NULL,
  notes TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (employee_id),
  UNIQUE KEY uk_employees_no (employee_no),
  UNIQUE KEY uk_employees_national_id (national_id),
  KEY idx_employees_name (full_name),
  KEY idx_employees_status (employment_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE user_accounts (
  account_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  username VARCHAR(50) NOT NULL,
  employee_id BIGINT UNSIGNED NULL,
  role_id BIGINT UNSIGNED NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  is_enabled TINYINT(1) NOT NULL DEFAULT 1,
  last_login_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (account_id),
  UNIQUE KEY uk_user_accounts_username (username),
  UNIQUE KEY uk_user_accounts_employee (employee_id),
  KEY idx_user_accounts_role (role_id),
  CONSTRAINT fk_user_accounts_employee
    FOREIGN KEY (employee_id) REFERENCES employees (employee_id),
  CONSTRAINT fk_user_accounts_role
    FOREIGN KEY (role_id) REFERENCES roles (role_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE customers (
  customer_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_no VARCHAR(30) NOT NULL,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(255) NULL,
  mobile_phone VARCHAR(30) NOT NULL,
  source_id BIGINT UNSIGNED NULL,
  current_stage_id BIGINT UNSIGNED NOT NULL,
  current_salesperson_id BIGINT UNSIGNED NULL,
  created_date DATE NOT NULL,
  notes TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (customer_id),
  UNIQUE KEY uk_customers_no (customer_no),
  KEY idx_customers_name (full_name),
  KEY idx_customers_phone (mobile_phone),
  KEY idx_customers_stage (current_stage_id),
  KEY idx_customers_source (source_id),
  KEY idx_customers_salesperson (current_salesperson_id),
  CONSTRAINT fk_customers_source
    FOREIGN KEY (source_id) REFERENCES customer_sources (source_id),
  CONSTRAINT fk_customers_stage
    FOREIGN KEY (current_stage_id) REFERENCES customer_stages (stage_id),
  CONSTRAINT fk_customers_salesperson
    FOREIGN KEY (current_salesperson_id) REFERENCES employees (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE customer_preferences (
  customer_id BIGINT UNSIGNED NOT NULL,
  desired_vehicle_model VARCHAR(255) NULL,
  budget_range VARCHAR(100) NULL,
  production_year_range VARCHAR(100) NULL,
  color_preference VARCHAR(100) NULL,
  payment_method_id BIGINT UNSIGNED NULL,
  loan_assistance_needed TINYINT(1) NULL,
  trade_in_needed TINYINT(1) NULL,
  extra_requirements TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (customer_id),
  KEY idx_customer_preferences_payment_method (payment_method_id),
  CONSTRAINT fk_customer_preferences_customer
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
    ON DELETE CASCADE,
  CONSTRAINT fk_customer_preferences_payment_method
    FOREIGN KEY (payment_method_id) REFERENCES payment_methods (payment_method_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE customer_assignments (
  assignment_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id BIGINT UNSIGNED NOT NULL,
  salesperson_employee_id BIGINT UNSIGNED NOT NULL,
  assigned_by_employee_id BIGINT UNSIGNED NULL,
  assigned_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  unassigned_at DATETIME NULL,
  is_current TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (assignment_id),
  KEY idx_customer_assignments_customer (customer_id),
  KEY idx_customer_assignments_salesperson (salesperson_employee_id),
  KEY idx_customer_assignments_current (is_current),
  CONSTRAINT fk_customer_assignments_customer
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
    ON DELETE CASCADE,
  CONSTRAINT fk_customer_assignments_salesperson
    FOREIGN KEY (salesperson_employee_id) REFERENCES employees (employee_id),
  CONSTRAINT fk_customer_assignments_assigned_by
    FOREIGN KEY (assigned_by_employee_id) REFERENCES employees (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE customer_stage_history (
  customer_stage_history_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id BIGINT UNSIGNED NOT NULL,
  stage_id BIGINT UNSIGNED NOT NULL,
  started_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ended_at DATETIME NULL,
  changed_by_employee_id BIGINT UNSIGNED NULL,
  notes TEXT NULL,
  PRIMARY KEY (customer_stage_history_id),
  KEY idx_customer_stage_history_customer (customer_id),
  KEY idx_customer_stage_history_stage (stage_id),
  CONSTRAINT fk_customer_stage_history_customer
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
    ON DELETE CASCADE,
  CONSTRAINT fk_customer_stage_history_stage
    FOREIGN KEY (stage_id) REFERENCES customer_stages (stage_id),
  CONSTRAINT fk_customer_stage_history_changed_by
    FOREIGN KEY (changed_by_employee_id) REFERENCES employees (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE vehicles (
  vehicle_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  inventory_no VARCHAR(30) NOT NULL,
  plate_number VARCHAR(30) NOT NULL,
  brand VARCHAR(100) NOT NULL,
  model VARCHAR(150) NOT NULL,
  model_year SMALLINT UNSIGNED NULL,
  mileage_km INT UNSIGNED NULL,
  color VARCHAR(100) NULL,
  list_price DECIMAL(12,2) NULL,
  inventory_status_id BIGINT UNSIGNED NOT NULL,
  image_url VARCHAR(500) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (vehicle_id),
  UNIQUE KEY uk_vehicles_inventory_no (inventory_no),
  UNIQUE KEY uk_vehicles_plate_number (plate_number),
  KEY idx_vehicles_brand_model (brand, model),
  KEY idx_vehicles_year (model_year),
  KEY idx_vehicles_status (inventory_status_id),
  CONSTRAINT fk_vehicles_inventory_status
    FOREIGN KEY (inventory_status_id) REFERENCES vehicle_inventory_statuses (inventory_status_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE vehicle_registry (
  registry_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  vehicle_id BIGINT UNSIGNED NOT NULL,
  vin VARCHAR(50) NULL,
  fuel_type VARCHAR(50) NULL,
  engine_cc INT UNSIGNED NULL,
  certification_status_id BIGINT UNSIGNED NULL,
  registry_status VARCHAR(50) NULL,
  condition_notes TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (registry_id),
  UNIQUE KEY uk_vehicle_registry_vehicle (vehicle_id),
  UNIQUE KEY uk_vehicle_registry_vin (vin),
  KEY idx_vehicle_registry_certification (certification_status_id),
  CONSTRAINT fk_vehicle_registry_vehicle
    FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id)
    ON DELETE CASCADE,
  CONSTRAINT fk_vehicle_registry_certification
    FOREIGN KEY (certification_status_id) REFERENCES certification_statuses (certification_status_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE vehicle_reconditioning_records (
  reconditioning_record_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  vehicle_id BIGINT UNSIGNED NOT NULL,
  reconditioning_date DATE NOT NULL,
  item_name VARCHAR(255) NOT NULL,
  cost_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
  reconditioning_status_id BIGINT UNSIGNED NOT NULL,
  notes TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (reconditioning_record_id),
  KEY idx_vehicle_reconditioning_vehicle (vehicle_id),
  KEY idx_vehicle_reconditioning_date (reconditioning_date),
  KEY idx_vehicle_reconditioning_status (reconditioning_status_id),
  CONSTRAINT fk_vehicle_reconditioning_vehicle
    FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id)
    ON DELETE CASCADE,
  CONSTRAINT fk_vehicle_reconditioning_status
    FOREIGN KEY (reconditioning_status_id) REFERENCES reconditioning_statuses (reconditioning_status_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE procurements (
  procurement_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  procurement_no VARCHAR(30) NOT NULL,
  vehicle_id BIGINT UNSIGNED NULL,
  plate_number VARCHAR(30) NULL,
  brand VARCHAR(100) NOT NULL,
  model VARCHAR(150) NOT NULL,
  model_year SMALLINT UNSIGNED NULL,
  engine_cc INT UNSIGNED NULL,
  color VARCHAR(100) NULL,
  purchase_price DECIMAL(12,2) NOT NULL DEFAULT 0,
  cost_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
  procurement_date DATE NOT NULL,
  certification_status_id BIGINT UNSIGNED NULL,
  remarks TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (procurement_id),
  UNIQUE KEY uk_procurements_no (procurement_no),
  KEY idx_procurements_vehicle (vehicle_id),
  KEY idx_procurements_plate (plate_number),
  KEY idx_procurements_date (procurement_date),
  KEY idx_procurements_certification (certification_status_id),
  CONSTRAINT fk_procurements_vehicle
    FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id),
  CONSTRAINT fk_procurements_certification
    FOREIGN KEY (certification_status_id) REFERENCES certification_statuses (certification_status_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE orders (
  order_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_no VARCHAR(30) NOT NULL,
  customer_id BIGINT UNSIGNED NOT NULL,
  vehicle_id BIGINT UNSIGNED NOT NULL,
  salesperson_employee_id BIGINT UNSIGNED NULL,
  order_date DATE NOT NULL,
  order_status VARCHAR(50) NOT NULL,
  payment_method_id BIGINT UNSIGNED NULL,
  sale_price DECIMAL(12,2) NOT NULL DEFAULT 0,
  deposit_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
  estimated_delivery_date DATE NULL,
  notes TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (order_id),
  UNIQUE KEY uk_orders_no (order_no),
  KEY idx_orders_customer (customer_id),
  KEY idx_orders_vehicle (vehicle_id),
  KEY idx_orders_salesperson (salesperson_employee_id),
  KEY idx_orders_order_date (order_date),
  KEY idx_orders_status (order_status),
  CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id),
  CONSTRAINT fk_orders_vehicle
    FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id),
  CONSTRAINT fk_orders_salesperson
    FOREIGN KEY (salesperson_employee_id) REFERENCES employees (employee_id),
  CONSTRAINT fk_orders_payment_method
    FOREIGN KEY (payment_method_id) REFERENCES payment_methods (payment_method_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE accounting_records (
  accounting_record_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  accounting_no VARCHAR(30) NOT NULL,
  order_id BIGINT UNSIGNED NULL,
  vehicle_id BIGINT UNSIGNED NOT NULL,
  certification_status_id BIGINT UNSIGNED NULL,
  purchase_price DECIMAL(12,2) NOT NULL DEFAULT 0,
  prep_cost DECIMAL(12,2) NOT NULL DEFAULT 0,
  commission_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
  sale_price DECIMAL(12,2) NULL,
  deposit_amount DECIMAL(12,2) NULL,
  balance_amount DECIMAL(12,2) NULL,
  loan_term_months SMALLINT UNSIGNED NULL,
  sale_date DATE NULL,
  remarks TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (accounting_record_id),
  UNIQUE KEY uk_accounting_records_no (accounting_no),
  KEY idx_accounting_records_order (order_id),
  KEY idx_accounting_records_vehicle (vehicle_id),
  KEY idx_accounting_records_sale_date (sale_date),
  KEY idx_accounting_records_certification (certification_status_id),
  CONSTRAINT fk_accounting_records_order
    FOREIGN KEY (order_id) REFERENCES orders (order_id),
  CONSTRAINT fk_accounting_records_vehicle
    FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id),
  CONSTRAINT fk_accounting_records_certification
    FOREIGN KEY (certification_status_id) REFERENCES certification_statuses (certification_status_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE document_records (
  document_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  document_no VARCHAR(30) NOT NULL,
  order_id BIGINT UNSIGNED NULL,
  customer_id BIGINT UNSIGNED NULL,
  salesperson_employee_id BIGINT UNSIGNED NULL,
  document_type VARCHAR(100) NOT NULL,
  file_name VARCHAR(255) NULL,
  file_path VARCHAR(500) NULL,
  file_mime_type VARCHAR(100) NULL,
  file_size_bytes BIGINT UNSIGNED NULL,
  created_date DATE NOT NULL,
  notes TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (document_id),
  UNIQUE KEY uk_document_records_no (document_no),
  KEY idx_document_records_order (order_id),
  KEY idx_document_records_customer (customer_id),
  KEY idx_document_records_salesperson (salesperson_employee_id),
  KEY idx_document_records_created_date (created_date),
  CONSTRAINT fk_document_records_order
    FOREIGN KEY (order_id) REFERENCES orders (order_id),
  CONSTRAINT fk_document_records_customer
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id),
  CONSTRAINT fk_document_records_salesperson
    FOREIGN KEY (salesperson_employee_id) REFERENCES employees (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO roles (role_code, role_name) VALUES
  ('SYSTEM_ADMIN', '系統管理員'),
  ('SALES', '業務'),
  ('ACCOUNTING', '帳務')
ON DUPLICATE KEY UPDATE role_name = VALUES(role_name);

INSERT INTO payment_methods (method_code, method_name) VALUES
  ('CASH_TRANSFER', '現金匯款'),
  ('BANK_LOAN', '銀行貸款'),
  ('CORPORATE_LEASE', '企業租賃'),
  ('FULL_PAYMENT', '全額付清'),
  ('INSTALLMENT', '分期付款')
ON DUPLICATE KEY UPDATE method_name = VALUES(method_name);

INSERT INTO customer_sources (source_name) VALUES
  ('8891汽車網'),
  ('FB粉絲專頁'),
  ('LINE 官方帳號'),
  ('客戶介紹'),
  ('WeWanted 購車幫'),
  ('展間來店')
ON DUPLICATE KEY UPDATE source_name = VALUES(source_name);

INSERT INTO customer_stages (stage_code, stage_name, sort_order) VALUES
  ('UNASSIGNED', '待分配業務', 1),
  ('NEEDS_CONFIRMED', '需求已確認', 2),
  ('VISITED_SHOWROOM', '已到店體驗', 3),
  ('QUOTE_SENT', '報價已送出', 4),
  ('CONTRACT_SIGNED', '合約已簽署', 5),
  ('DEAL_COMPLETED', '交易已完成', 6)
ON DUPLICATE KEY UPDATE
  stage_name = VALUES(stage_name),
  sort_order = VALUES(sort_order);

INSERT INTO vehicle_inventory_statuses (status_code, status_name) VALUES
  ('IN_STOCK', '在庫中'),
  ('FOR_SALE', '販售中'),
  ('SOLD', '已成交'),
  ('PENDING_INSPECTION', '待檢查')
ON DUPLICATE KEY UPDATE status_name = VALUES(status_name);

INSERT INTO certification_statuses (status_code, status_name) VALUES
  ('CERTIFIABLE', '可認證'),
  ('NOT_CERTIFIABLE', '不可認證'),
  ('UNCERTIFIED', '未認證'),
  ('SAVE', 'SAVE 認證'),
  ('HOT', 'HOT 認證'),
  ('CERTIFIED', '已認證')
ON DUPLICATE KEY UPDATE status_name = VALUES(status_name);

INSERT INTO reconditioning_statuses (status_code, status_name) VALUES
  ('PENDING_ACCEPTANCE', '待驗收'),
  ('IN_PROGRESS', '進行中'),
  ('COMPLETED', '已完成'),
  ('CANCELLED', '已取消')
ON DUPLICATE KEY UPDATE status_name = VALUES(status_name);

-- 設計說明
-- 1. 客戶管理、客戶分配、個人漏斗分析頁面共用 customers、customer_assignments、customer_stage_history。
-- 2. 業務中心與帳號管理有人員欄位重疊，因此拆分為 employees 與 user_accounts。
-- 3. 車輛管理、車籍管理、車輛詳細頁共用 vehicles、vehicle_registry、vehicle_reconditioning_records。
-- 4. 訂單管理是交易主軸，會計管理額外保留 accounting_records 以承接收車價、整備成本、訂金、尾款、貸款期數與抽成。
-- 5. 文件管理目前畫面偏向訂單文件留存，因此 document_records 可同時關聯 customer 與 order。