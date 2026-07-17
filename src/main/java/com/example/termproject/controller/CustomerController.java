package com.example.termproject.controller;

import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/customers")
@CrossOrigin(origins = "*")
public class CustomerController {

    @Autowired
    private JdbcTemplate jdbcTemplate;

    // 1. 新增與更新客戶資料 (自動處理 1 欄拆 2 欄與新三張表外鍵映射)

    // 141

    // @PostMapping("/add")
    // public String addCustomer(@RequestBody Map<String, Object> data) {

    // String customerId = "";
    // if (data.get("customer_id") != null) {
    // customerId = data.get("customer_id").toString().trim();
    // }

    // if (customerId.isEmpty()) {
    // return "{\"status\": \"error\", \"message\": \"後端接收失敗：客戶編號不能為空！\"}";
    // }

    // // 將前端傳入的中文狀態，無縫轉化為您資料庫新表 customer_statuses 的主鍵 ID (1,2,3...)
    // String statusStr = data.get("customer_status_id") != null ?
    // data.get("customer_status_id").toString().trim()
    // : "";
    // Integer statusId = 1;
    // if ("需求已確認".equals(statusStr))
    // statusId = 2;
    // else if ("已到店體驗".equals(statusStr))
    // statusId = 3;
    // else if ("報價已送出".equals(statusStr))
    // statusId = 4;
    // else if ("合約已簽署".equals(statusStr))
    // statusId = 5;
    // else if ("交易已完成".equals(statusStr))
    // statusId = 6;

    @PostMapping("/add")
    public String addCustomer(@RequestBody Map<String, Object> data) {
        // 🌟 改用專屬的變數名稱，徹底隔絕與檔案中任何地方的重複宣告衝突！
        String myCheckSql = "";
        Integer myCount = 0;

        String customerId = "";
        if (data.get("customer_id") != null) {
            customerId = data.get("customer_id").toString().trim();
        }

        if (customerId.isEmpty()) {
            return "{\"status\": \"error\", \"message\": \"後端接收失敗：客戶編號不能為空！\"}";
        }

        // 143

        // === 🌟 建立日期安全攔截防線：禁止超過當天 ===
        if (data.get("customer_created_at") != null || data.get("modaldate") != null) {
            // 同時相容您前後端可能映射的兩種日期 Key 值名稱
            String rawDate = data.get("customer_created_at") != null ? data.get("customer_created_at").toString().trim()
                    : data.get("modaldate").toString().trim();

            if (!rawDate.isEmpty()) {
                try {
                    // 將前端傳過來的橫線或斜線日期格式統一轉成 Java 比較格式
                    String formattedRawDate = rawDate.replace("/", "-");
                    java.time.LocalDate inputDate = java.time.LocalDate.parse(formattedRawDate);
                    java.time.LocalDate today = java.time.LocalDate.now();

                    // 核心邏輯：如果輸入日期在今天之後 (未來)，精準攔截！
                    if (inputDate.isAfter(today)) {
                        System.out.println("【後端攔截】偵測到不合理日期，拒絕寫入：" + rawDate);
                        return "{\"status\": \"error\", \"message\": \"後端攔截失敗：建立日期不可超過填入日期當天(未來時間)！\"}";
                    }
                } catch (Exception e) {
                    System.out.println("日期解析失敗跳過檢查：" + e.getMessage());
                }
            }
        }

        // /143

        // 🌟 核心防線：配合前端隱藏狀態，後端進行安全控制
        Integer statusId = 1;

        myCheckSql = "SELECT COUNT(*) FROM customers WHERE UPPER(RTRIM(LTRIM(customer_id))) = UPPER(?)";
        myCount = jdbcTemplate.queryForObject(myCheckSql, Integer.class, customerId);

        if (myCount != null && myCount > 0) {
            String getStatusSql = "SELECT customer_status_id FROM customers WHERE customer_id = ?";
            statusId = jdbcTemplate.queryForObject(getStatusSql, Integer.class, customerId);
        } else {
            if (data.get("customer_status_id") != null) {
                String statusStr = data.get("customer_status_id").toString().trim();
                if ("需求已確認".equals(statusStr))
                    statusId = 2;
                else if ("已到店體驗".equals(statusStr))
                    statusId = 3;
                else if ("報價已送出".equals(statusStr))
                    statusId = 4;
                else if ("合約已簽署".equals(statusStr))
                    statusId = 5;
                else if ("交易已完成".equals(statusStr))
                    statusId = 6;
            }
        }

        // /141

        // 將前端傳入的中文客源，無縫轉化為您資料庫新表 customer_sources 的主鍵 ID
        String sourceStr = data.get("source_id") != null ? data.get("source_id").toString().trim() : "";
        Integer sourceId = 1;
        if ("汽車論壇".equals(sourceStr))
            sourceId = 2;
        else if ("網路訊息".equals(sourceStr))
            sourceId = 3;
        else if ("親友介紹".equals(sourceStr))
            sourceId = 4;
        else if ("車主介紹".equals(sourceStr))
            sourceId = 5;
        else if ("其他".equals(sourceStr))
            sourceId = 6;

        // 處理 bit 欄位轉換
        Object rawLoan = data.get("customer_loan_assistance_required");
        Integer loanBit = (rawLoan != null
                && ("1".equals(rawLoan.toString()) || "true".equalsIgnoreCase(rawLoan.toString()))) ? 1 : 0;

        Object rawTrade = data.get("customer_trade_in_required");
        Integer tradeBit = (rawTrade != null
                && ("1".equals(rawTrade.toString()) || "true".equalsIgnoreCase(rawTrade.toString()))) ? 1 : 0;

        // 處理 BigDecimal 預算轉換 (1欄拆2欄型態防爆)
        java.math.BigDecimal budgetMin = null;
        java.math.BigDecimal budgetMax = null;
        try {
            if (data.get("customer_budget_min") != null
                    && !data.get("customer_budget_min").toString().trim().isEmpty()) {
                budgetMin = new java.math.BigDecimal(data.get("customer_budget_min").toString().trim());
            }
            if (data.get("customer_budget_max") != null
                    && !data.get("customer_budget_max").toString().trim().isEmpty()) {
                budgetMax = new java.math.BigDecimal(data.get("customer_budget_max").toString().trim());
            }
        } catch (Exception e) {
        }

        // 處理年份起迄轉換 (1欄拆2欄型態防爆)
        Integer yearFrom = null;
        Integer yearTo = null;
        try {
            if (data.get("customer_preferred_year_from") != null
                    && !data.get("customer_preferred_year_from").toString().trim().isEmpty()) {
                yearFrom = Integer.parseInt(data.get("customer_preferred_year_from").toString().trim());
            }
            if (data.get("customer_preferred_year_to") != null
                    && !data.get("customer_preferred_year_to").toString().trim().isEmpty()) {
                yearTo = Integer.parseInt(data.get("customer_preferred_year_to").toString().trim());
            }
        } catch (Exception e) {
        }

        // 查詢是否已存在新表中
        String checkSql = "SELECT COUNT(*) FROM customers WHERE UPPER(RTRIM(LTRIM(customer_id))) = UPPER(?)";
        Integer count = jdbcTemplate.queryForObject(checkSql, Integer.class, customerId);

        // 後端防呆攔截：車型與預算不能同時為空
        String mCarModel = data.get("customer_preferred_model") != null
                ? data.get("customer_preferred_model").toString().trim()
                : "";
        if (mCarModel.isEmpty() && budgetMin == null && budgetMax == null) {
            return "{\"status\": \"error\", \"message\": \"後端攔截：購車偏好的「偏好車型」與「預算區間」至少需填寫其中一項！\"}";
        }

        try {
            if (count != null && count > 0) {
                // === 2. 已存在 ➡️ 執行更新 (UPDATE 新表與新欄位) ===
                System.out.println("檢查結果：編號已存在，執行新表 UPDATE 流程。");
                String updateSql = "UPDATE customers SET " +
                        "customer_status_id = ?, customer_name = ?, customer_email = ?, customer_phone = ?, " +
                        "customer_national_id = ?, customer_type = ?, customer_preferred_model = ?, " +
                        "customer_budget_min = ?, customer_budget_max = ?, customer_preferred_year_from = ?, customer_preferred_year_to = ?, "
                        +
                        "customer_preferred_color = ?, customer_payment_method = ?, customer_loan_assistance_required = ?, "
                        +
                        "customer_trade_in_required = ?, source_id = ?, customer_note = ?, updated_at = GETDATE() " +
                        "WHERE customer_id = ?";

                jdbcTemplate.update(updateSql, statusId, data.get("customer_name"), data.get("customer_email"),
                        data.get("customer_phone"),
                        data.get("customer_national_id"), data.get("customer_type"),
                        data.get("customer_preferred_model"),
                        budgetMin, budgetMax, yearFrom, yearTo, data.get("customer_preferred_color"),
                        data.get("customer_payment_method"),
                        loanBit, tradeBit, sourceId, data.get("customer_note"), customerId);
                return "{\"status\": \"success\", \"message\": \"客戶新資料已成功更新！\"}";
            } else {
                // === 3. 不存在 ➡️ 執行新增 ===
                System.out.println("檢查結果：新編號，執行新表 INSERT 流程。");
                String insertSql = "INSERT INTO customers (customer_id, assigned_salesperson_id, customer_status_id, customer_name, customer_email, "
                        +
                        "customer_phone, customer_national_id, customer_type, customer_preferred_model, " +
                        "customer_budget_min, customer_budget_max, customer_preferred_year_from, customer_preferred_year_to, "
                        +
                        "customer_preferred_color, customer_payment_method, customer_loan_assistance_required, " +
                        "customer_trade_in_required, source_id, customer_note, customer_created_at, is_deleted) " +
                        "VALUES (?, 'SYSTEM', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, GETDATE(), 0)";

                jdbcTemplate.update(insertSql, customerId, statusId, data.get("customer_name"),
                        data.get("customer_email"), data.get("customer_phone"),
                        data.get("customer_national_id"), data.get("customer_type"),
                        data.get("customer_preferred_model"),
                        budgetMin, budgetMax, yearFrom, yearTo, data.get("customer_preferred_color"),
                        data.get("customer_payment_method"),
                        loanBit, tradeBit, sourceId, data.get("customer_note"));
                return "{\"status\": \"success\", \"message\": \"新客戶資料已成功寫入新資料表！\"}";
            }
        } catch (Exception e) {
            e.printStackTrace();
            return "{\"status\": \"error\", \"message\": \"新資料表執行失敗: " + e.getMessage() + "\"}";
        }
    }

    // 2. 動態複合條件查詢 (防爆安全版：完美對齊新 customers 表，防範空資料庫噴 400 錯誤)
    @GetMapping("/list")
    public List<Map<String, Object>> getCustomerList(
            @RequestParam(value = "keyword", required = false) String keyword,
            @RequestParam(value = "status", required = false) String status,
            @RequestParam(value = "startDate", required = false) String startDate,
            @RequestParam(value = "endDate", required = false) String endDate) {

        System.out.println("====== 後端接收動態複合查詢 ======");

        StringBuilder sql = new StringBuilder("SELECT * FROM customers WHERE is_deleted = 0 ");
        List<Object> params = new java.util.ArrayList<>();

        if (keyword != null && !keyword.trim().isEmpty()) {
            sql.append("AND (customer_name LIKE ? OR customer_phone LIKE ?) ");
            params.add("%" + keyword.trim() + "%");
            params.add("%" + keyword.trim() + "%");
        }

        if (status != null && !status.trim().isEmpty() && !"客戶狀態".equals(status.trim())) {
            sql.append("AND customer_status_id = ? ");
            params.add(status.trim());
        }

        if (startDate != null && !startDate.trim().isEmpty() && endDate != null && !endDate.trim().isEmpty()) {
            sql.append("AND customer_created_at BETWEEN ? AND ? ");
            params.add(startDate.trim());
            params.add(endDate.trim());
        }

        sql.append("ORDER BY customer_id ASC");
        return jdbcTemplate.queryForList(sql.toString(), params.toArray());
    }

    // 3. 軟刪除客戶
    @PostMapping("/delete/{id}")
    public String deleteCustomer(@PathVariable String id) {
        String sql = "UPDATE customers SET is_deleted = 1 WHERE customer_id = ?";
        try {
            jdbcTemplate.update(sql, id);
            return "{\"status\": \"success\", \"message\": \"資料已移至回收桶！\"}";
        } catch (Exception e) {
            return "{\"status\": \"error\", \"message\": \"" + e.getMessage() + "\"}";
        }
    }

    // 4. 匯出客戶資料至 Excel 格式 (與新 25 個欄位及新表排版完美對齊)
    @GetMapping("/export")
    public void exportCustomerToExcel(
            @RequestParam(value = "keyword", required = false) String keyword,

            @RequestParam(value = "status", required = false) String status,
            @RequestParam(value = "startDate", required = false) String startDate,
            @RequestParam(value = "endDate", required = false) String endDate,
            jakarta.servlet.http.HttpServletResponse response) throws java.io.IOException {

        response.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
        response.setHeader("Content-Disposition", "attachment; filename=customer_export.xlsx");

        StringBuilder sql = new StringBuilder("SELECT * FROM customers WHERE is_deleted = 0 ");
        List params = new java.util.ArrayList<>();

        if (keyword != null && !keyword.trim().isEmpty()) {
            sql.append("AND (customer_name LIKE ? OR customer_phone LIKE ?) ");
            params.add("%" + keyword.trim() + "%");
            params.add("%" + keyword.trim() + "%");
        }

        sql.append("ORDER BY customer_id ASC");

        List<Map<String, Object>> list = jdbcTemplate.queryForList(sql.toString(), params.toArray());

        org.apache.poi.ss.usermodel.Workbook workbook = new org.apache.poi.xssf.usermodel.XSSFWorkbook();
        org.apache.poi.ss.usermodel.Sheet sheet = workbook.createSheet("客戶資料列表");
        // 138
        // String[] headers = { "客戶編號", "建立日期", "客戶狀態 ID", "客戶姓名", "客戶類別", "電子郵件",
        // "聯絡電話", "身份證字號", "車型愛好", "最低預算", "最高預算",
        // "年份從", "年份至", "顏色偏好", "付款方式", "貸款需求", "舊車換新", "客戶來源 ID", "備註" };
        // String[] keys = { "customer_id", "customer_created_at", "customer_status_id",
        // "customer_name", "customer_type",
        // "customer_email", "customer_phone", "customer_national_id",
        // "customer_preferred_model",
        // "customer_budget_min", "customer_budget_max", "customer_preferred_year_from",
        // "customer_preferred_year_to", "customer_preferred_color",
        // "customer_payment_method",
        // "customer_loan_assistance_required", "customer_trade_in_required",
        // "source_id", "customer_note" };

        String[] headers = { "客戶編號", "建立日期", "客戶狀態 ID", "客戶姓名", "電子郵件", "聯絡電話", "身份證字號", "車型愛好", "最低預算", "最高預算", "年份從",
                "年份至", "顏色偏好", "偏好付款方式", "貸款需求", "舊車換新", "客戶來源 ID", "備註" };
        String[] keys = { "customer_id", "customer_created_at", "customer_status_id", "customer_name", "customer_email",
                "customer_phone", "customer_national_id", "customer_preferred_model", "customer_budget_min",
                "customer_budget_max", "customer_preferred_year_from", "customer_preferred_year_to",
                "customer_preferred_color", "customer_payment_method", "customer_loan_assistance_required",
                "customer_trade_in_required", "source_id", "customer_note" };

        // /138
        org.apache.poi.ss.usermodel.Row headerRow = sheet.createRow(0);
        for (int i = 0; i < headers.length; i++) {
            headerRow.createCell(i).setCellValue(headers[i]);
        }

        int rowNum = 1;
        for (Map<String, Object> rowData : list) {
            org.apache.poi.ss.usermodel.Row row = sheet.createRow(rowNum++);
            for (int i = 0; i < keys.length; i++) {
                Object value = rowData.get(keys[i]);
                row.createCell(i).setCellValue(value != null ? value.toString() : "");
            }
        }

        for (int i = 0; i < headers.length; i++) {
            sheet.autoSizeColumn(i);
            int currentWidth = sheet.getColumnWidth(i);
            sheet.setColumnWidth(i, currentWidth + 2500);
        }

        workbook.write(response.getOutputStream());
        workbook.close();
    }
}

// // <!-- 我自己修改的開始118，感謝協助 -->

// package com.example.termproject.controller;

// import java.util.List;
// import java.util.Map;

// import org.springframework.beans.factory.annotation.Autowired;
// import org.springframework.jdbc.core.JdbcTemplate;
// import org.springframework.web.bind.annotation.CrossOrigin;
// import org.springframework.web.bind.annotation.GetMapping;
// import org.springframework.web.bind.annotation.PathVariable;
// import org.springframework.web.bind.annotation.PostMapping;
// import org.springframework.web.bind.annotation.RequestBody;
// import org.springframework.web.bind.annotation.RequestMapping;
// import org.springframework.web.bind.annotation.RequestParam;
// import org.springframework.web.bind.annotation.RestController;

// @RestController
// @RequestMapping("/api/customers")
// @CrossOrigin(origins = "*")
// public class CustomerController {

// @Autowired
// private JdbcTemplate jdbcTemplate;

// @PostMapping("/add")
// public String addCustomer(@RequestBody Map<String, Object> data) {

// String customerId = "";
// if (data.get("customer_id") != null) {
// customerId = data.get("customer_id").toString().trim();
// }

// System.out.println("====== 後端接收檢查 ======");
// System.out.println("提取出的新客戶編號 customer_id: [" + customerId + "]");

// if (customerId.isEmpty()) {
// return "{\"status\": \"error\", \"message\": \"後端接收失敗：客戶編號不能為空！\"}";
// }

// // 🌟 核心關聯重構：將前端傳入的中文狀態，無縫轉化為您資料庫新表 customer_statuses 的主鍵 ID (1,2,3...)
// String statusStr = data.get("customer_status_id") != null ?
// data.get("customer_status_id").toString().trim()
// : "";
// Integer statusId = 1; // 預設為 1 (待分配業務)
// if ("需求已確認".equals(statusStr))
// statusId = 2;
// else if ("已到店體驗".equals(statusStr))
// statusId = 3;
// else if ("報價已送出".equals(statusStr))
// statusId = 4;
// else if ("合約已簽署".equals(statusStr))
// statusId = 5;
// else if ("交易已完成".equals(statusStr))
// statusId = 6;

// // 🌟 核心關聯重構：將前端傳入的中文客源，無縫轉化為您資料庫新表 customer_sources 的主鍵 ID
// String sourceStr = data.get("source_id") != null ?
// data.get("source_id").toString().trim() : "";
// Integer sourceId = 1; // 預設為 1
// if ("汽車論壇".equals(sourceStr))
// sourceId = 2;
// else if ("網路訊息".equals(sourceStr))
// sourceId = 3;
// else if ("親友介紹".equals(sourceStr))
// sourceId = 4;
// else if ("車主介紹".equals(sourceStr))
// sourceId = 5;
// else if ("其他".equals(sourceStr))
// sourceId = 6;

// // 處理 bit 欄位安全轉換
// Object rawLoan = data.get("customer_loan_assistance_required");
// Integer loanBit = (rawLoan != null
// && ("1".equals(rawLoan.toString()) ||
// "true".equalsIgnoreCase(rawLoan.toString()))) ? 1 : 0;

// Object rawTrade = data.get("customer_trade_in_required");
// Integer tradeBit = (rawTrade != null
// && ("1".equals(rawTrade.toString()) ||
// "true".equalsIgnoreCase(rawTrade.toString()))) ? 1 : 0;

// // 處理 BigDecimal 預算轉換 (1欄拆2欄型態防爆)
// java.math.BigDecimal budgetMin = null;
// java.math.BigDecimal budgetMax = null;
// try {
// if (data.get("customer_budget_min") != null
// && !data.get("customer_budget_min").toString().trim().isEmpty()) {
// budgetMin = new
// java.math.BigDecimal(data.get("customer_budget_min").toString().trim());
// }
// if (data.get("customer_budget_max") != null
// && !data.get("customer_budget_max").toString().trim().isEmpty()) {
// budgetMax = new
// java.math.BigDecimal(data.get("customer_budget_max").toString().trim());
// }
// } catch (Exception e) {
// }

// // 處理年份安全轉換 (1欄拆2欄型態防爆)
// Integer yearFrom = null;
// Integer yearTo = null;
// try {
// if (data.get("customer_preferred_year_from") != null
// && !data.get("customer_preferred_year_from").toString().trim().isEmpty()) {
// yearFrom =
// Integer.parseInt(data.get("customer_preferred_year_from").toString().trim());
// }
// if (data.get("customer_preferred_year_to") != null
// && !data.get("customer_preferred_year_to").toString().trim().isEmpty()) {
// yearTo =
// Integer.parseInt(data.get("customer_preferred_year_to").toString().trim());
// }
// } catch (Exception e) {
// }

// // 查詢客戶是否已存在新表中
// String checkSql = "SELECT COUNT(*) FROM customers WHERE
// UPPER(RTRIM(LTRIM(customer_id))) = UPPER(?)";
// Integer count = jdbcTemplate.queryForObject(checkSql, Integer.class,
// customerId);

// // 後端防呆攔截：車型與預算不能同時為空
// String mCarModel = data.get("customer_preferred_model") != null
// ? data.get("customer_preferred_model").toString().trim()
// : "";
// if (mCarModel.isEmpty() && budgetMin == null && budgetMax == null) {
// return "{\"status\": \"error\", \"message\":
// \"後端攔截：購車偏好的「偏好車型」與「預算區間」至少需填寫其中一項！\"}";
// }

// try {
// if (count != null && count > 0) {
// // === 2. 已存在 ➡️ 更新 ===
// System.out.println("檢查結果：編號已存在，執行新表 UPDATE 流程。");
// String updateSql = "UPDATE customers SET " +
// "customer_status_id = ?, customer_name = ?, customer_email = ?,
// customer_phone = ?, " +
// "customer_national_id = ?, customer_type = ?, customer_preferred_model = ?, "
// +
// "customer_budget_min = ?, customer_budget_max = ?,
// customer_preferred_year_from = ?, customer_preferred_year_to = ?, "
// +
// "customer_preferred_color = ?, customer_payment_method = ?,
// customer_loan_assistance_required = ?, "
// +
// "customer_trade_in_required = ?, source_id = ?, customer_note = ?, updated_at
// = GETDATE() " +
// "WHERE customer_id = ?";

// jdbcTemplate.update(updateSql, statusId, data.get("customer_name"),
// data.get("customer_email"),
// data.get("customer_phone"),
// data.get("customer_national_id"), data.get("customer_type"),
// data.get("customer_preferred_model"),
// budgetMin, budgetMax, yearFrom, yearTo, data.get("customer_preferred_color"),
// data.get("customer_payment_method"),
// loanBit, tradeBit, sourceId, data.get("customer_note"), customerId);
// return "{\"status\": \"success\", \"message\": \"客戶新資料已成功更新！\"}";
// } else {
// // === 3. 不存在 ➡️ 新增 ===
// System.out.println("檢查結果：新編號，執行新表 INSERT 流程。");
// String insertSql = "INSERT INTO customers (customer_id,
// assigned_salesperson_id, customer_status_id, customer_name, customer_email, "
// +
// "customer_phone, customer_national_id, customer_type,
// customer_preferred_model, " +
// "customer_budget_min, customer_budget_max, customer_preferred_year_from,
// customer_preferred_year_to, "
// +
// "customer_preferred_color, customer_payment_method,
// customer_loan_assistance_required, " +
// "customer_trade_in_required, source_id, customer_note, customer_created_at,
// is_deleted) " +
// "VALUES (?, 'SYSTEM', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
// GETDATE(), 0)";

// jdbcTemplate.update(insertSql, customerId, statusId,
// data.get("customer_name"),
// data.get("customer_email"), data.get("customer_phone"),
// data.get("customer_national_id"), data.get("customer_type"),
// data.get("customer_preferred_model"),
// budgetMin, budgetMax, yearFrom, yearTo, data.get("customer_preferred_color"),
// data.get("customer_payment_method"),
// loanBit, tradeBit, sourceId, data.get("customer_note"));
// return "{\"status\": \"success\", \"message\": \"新客戶資料已成功寫入新資料表！\"}";
// }
// } catch (Exception e) {
// e.printStackTrace();
// return "{\"status\": \"error\", \"message\": \"新資料表執行失敗: " + e.getMessage() +
// "\"}";
// }
// }

// // <!--我自己修改的結束130-->

// try

// {
// if (count != null && count > 0) {
// // === 2. 已存在 ➡️ 執行更新 (UPDATE 新表與新欄位) ===
// System.out.println("檢查結果：編號已存在，執行新表 UPDATE 流程。");
// String updateSql = "UPDATE customers SET " +
// "customer_status_id = ?, customer_name = ?, customer_email = ?,
// customer_phone = ?, " +
// "customer_national_id = ?, customer_type = ?, customer_preferred_model = ?, "
// +
// "customer_budget_min = ?, customer_budget_max = ?,
// customer_preferred_year_from = ?, customer_preferred_year_to = ?, "
// +
// "customer_preferred_color = ?, customer_payment_method = ?,
// customer_loan_assistance_required = ?, "
// +
// "customer_trade_in_required = ?, source_id = ?, customer_note = ?, updated_at
// = GETDATE() " +
// "WHERE customer_id = ?";

// jdbcTemplate.update(updateSql,
// data.get("customer_status_id"),
// data.get("customer_name"),
// data.get("customer_email"),
// data.get("customer_phone"),
// data.get("customer_national_id"),
// data.get("customer_type"),
// data.get("customer_preferred_model"),
// budgetMin,
// budgetMax,
// yearFrom,
// yearTo,
// data.get("customer_preferred_color"),
// data.get("customer_payment_method"),
// loanBit,
// tradeBit,
// data.get("source_id"),
// data.get("customer_note"),
// customerId);
// return "{\"status\": \"success\", \"message\": \"客戶新資料已成功更新！\"}";
// } else {
// // === 3. 不存在 ➡️ 執行新增 (INSERT 新表與新欄位，排除 customer_seq 流水號，補上預設業務人員代號) ===
// System.out.println("檢查結果：新編號，執行新表 INSERT 流程。");

// // <!-- 我自己修改的開始122，感謝協助 -->

// // String insertSql = "INSERT INTO customers (customer_id,
// // assigned_salesperson_id, customer_status_id, customer_name,
// customer_email, "
// // +
// // "customer_phone, customer_national_id, customer_type,
// // customer_preferred_model, " +
// // "customer_budget_min, customer_budget_max, customer_preferred_year_from,
// // customer_preferred_year_to, "
// // +
// // "customer_preferred_color, customer_payment_method,
// // customer_loan_assistance_required, " +
// // "customer_trade_in_required, source_id, customer_note,
// customer_created_at,
// // is_deleted) " +
// // "VALUES (?, 'SYSTEM', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
// // GETDATE(), 0)";

// String insertSql = "INSERT INTO customers (customer_id,
// assigned_salesperson_id, customer_status_id, customer_name, customer_email, "
// +
// "customer_phone, customer_national_id, customer_type,
// customer_preferred_model, " +
// "customer_budget_min, customer_budget_max, customer_preferred_year_from,
// customer_preferred_year_to, "
// +
// "customer_preferred_color, customer_payment_method,
// customer_loan_assistance_required, " +
// "customer_trade_in_required, source_id, customer_note, customer_created_at,
// is_deleted) " +
// "VALUES (?, 'SYSTEM', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
// GETDATE(), 0)";

// // <!-- 我自己修改的結束122 -->

// jdbcTemplate.update(insertSql,
// customerId,
// data.get("customer_status_id"),
// data.get("customer_name"),
// data.get("customer_email"),
// data.get("customer_phone"),
// data.get("customer_national_id"),
// data.get("customer_type"),
// data.get("customer_preferred_model"),
// budgetMin,
// budgetMax,
// yearFrom,
// yearTo,
// data.get("customer_preferred_color"),
// data.get("customer_payment_method"),
// loanBit,
// tradeBit,
// data.get("source_id"),
// data.get("customer_note"));
// return "{\"status\": \"success\", \"message\": \"新客戶資料已成功寫入新資料表！\"}";
// }
// }catch(
// Exception e)
// {
// e.printStackTrace();
// return "{\"status\": \"error\", \"message\": \"新資料表執行失敗: " + e.getMessage() +
// "\"}";
// }
// }

// // 2. 動態複合條件查詢 (極致安全版：徹底防範空白日期導致 SQL Server 噴 400 錯誤)
// @GetMapping("/list")
// public List<Map<String, Object>> getCustomerList(
// @RequestParam(value = "keyword", required = false) String keyword,
// @RequestParam(value = "status", required = false) String status,
// @RequestParam(value = "startDate", required = false) String startDate,
// @RequestParam(value = "endDate", required = false) String endDate) {

// System.out.println("====== 後端接收動態複合查詢 ======");

// StringBuilder sql = new StringBuilder("SELECT * FROM customers WHERE
// is_deleted = 0 ");
// List<Object> params = new java.util.ArrayList<>();

// // 💡 只有當關鍵字真的有輸入時，才加入 SQL 條件
// if (keyword != null && !keyword.trim().isEmpty()) {
// sql.append("AND (customer_name LIKE ? OR customer_phone LIKE ?) ");
// params.add("%" + keyword.trim() + "%");
// params.add("%" + keyword.trim() + "%");
// }

// // 💡 只有當狀態真的有選擇時，才加入 SQL 條件
// if (status != null && !status.trim().isEmpty() &&
// !"客戶狀態".equals(status.trim())) {
// sql.append("AND customer_status_id = ? ");
// params.add(status.trim());
// }

// // 🌟 核心防爆關鍵：只有當起迄日期「同時不為空」且不是空字串時，才啟用 BETWEEN 查詢
// if (startDate != null && !startDate.trim().isEmpty() &&
// endDate != null && !endDate.trim().isEmpty()) {
// sql.append("AND customer_created_at BETWEEN ? AND ? ");
// params.add(startDate.trim());
// params.add(endDate.trim());
// }

// sql.append("ORDER BY customer_id ASC");
// return jdbcTemplate.queryForList(sql.toString(), params.toArray());
// }

// // 3. 軟刪除客戶 (完美切換至新表)
// @PostMapping("/delete/{id}")
// public String deleteCustomer(@PathVariable String id) {
// String sql = "UPDATE customers SET is_deleted = 1 WHERE customer_id = ?";
// try {
// int rows = jdbcTemplate.update(sql, id);
// if (rows > 0) {
// return "{\"status\": \"success\", \"message\": \"資料已成功移至新版資源回收桶！\"}";
// } else {
// return "{\"status\": \"error\", \"message\": \"找不到該客戶編號。\"}";
// }
// } catch (Exception e) {
// return "{\"status\": \"error\", \"message\": \"" + e.getMessage() + "\"}";
// }
// }

// // 4. 匯出客戶資料至 Excel 格式 (完美與新資料表及新 25 個欄位對齊)
// @GetMapping("/export")
// public void exportCustomerToExcel(
// @RequestParam(value = "keyword", required = false) String keyword,
// @RequestParam(value = "status", required = false) String status,
// @RequestParam(value = "startDate", required = false) String startDate,
// @RequestParam(value = "endDate", required = false) String endDate,
// jakarta.servlet.http.HttpServletResponse response) throws java.io.IOException
// {

// response.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
// response.setHeader("Content-Disposition", "attachment;
// filename=customer_export.xlsx");

// StringBuilder sql = new StringBuilder("SELECT * FROM customers WHERE
// is_deleted = 0 ");
// List<Object> params = new java.util.ArrayList<>();

// if (keyword != null && !keyword.trim().isEmpty()) {
// sql.append("AND (customer_name LIKE ? OR customer_phone LIKE ?) ");
// params.add("%" + keyword.trim() + "%");
// params.add("%" + keyword.trim() + "%");
// }
// sql.append("ORDER BY customer_id ASC");

// List<Map<String, Object>> list = jdbcTemplate.queryForList(sql.toString(),
// params.toArray());

// org.apache.poi.ss.usermodel.Workbook workbook = new
// org.apache.poi.xssf.usermodel.XSSFWorkbook();
// org.apache.poi.ss.usermodel.Sheet sheet = workbook.createSheet("客戶資料列表");

// String[] headers = { "客戶編號", "建立日期", "客戶狀態 ID", "客戶姓名", "客戶類別", "電子郵件",
// "聯絡電話", "身份證字號", "車型愛好", "最低預算", "最高預算",
// "年份從", "年份至", "顏色偏好", "付款方式", "貸款需求", "舊車換新", "客戶來源 ID", "備註" };
// String[] keys = { "customer_id", "customer_created_at", "customer_status_id",
// "customer_name", "customer_type",
// "customer_email", "customer_phone", "customer_national_id",
// "customer_preferred_model",
// "customer_budget_min", "customer_budget_max", "customer_preferred_year_from",
// "customer_preferred_year_to", "customer_preferred_color",
// "customer_payment_method",
// "customer_loan_assistance_required", "customer_trade_in_required",
// "source_id", "customer_note" };

// org.apache.poi.ss.usermodel.Row headerRow = sheet.createRow(0);
// for (int i = 0; i < headers.length; i++) {
// headerRow.createCell(i).setCellValue(headers[i]);
// }

// int rowNum = 1;
// for (Map<String, Object> rowData : list) {
// org.apache.poi.ss.usermodel.Row row = sheet.createRow(rowNum++);
// for (int i = 0; i < keys.length; i++) {
// Object value = rowData.get(keys[i]);
// row.createCell(i).setCellValue(value != null ? value.toString() : "");
// }
// }

// for (int i = 0; i < headers.length; i++) {
// sheet.autoSizeColumn(i);
// int currentWidth = sheet.getColumnWidth(i);
// sheet.setColumnWidth(i, currentWidth + 2500);
// }

// workbook.write(response.getOutputStream());
// workbook.close();
// }
// }

// <!--我自己修改的結束127-->

// <!-- 我自己修改的結束118 -->

// package com.example.termproject.controller;

// import java.util.List;
// import java.util.Map;

// import org.springframework.beans.factory.annotation.Autowired;
// import org.springframework.jdbc.core.JdbcTemplate;
// import org.springframework.web.bind.annotation.CrossOrigin;
// import org.springframework.web.bind.annotation.GetMapping;
// import org.springframework.web.bind.annotation.PathVariable;
// import org.springframework.web.bind.annotation.PostMapping;
// import org.springframework.web.bind.annotation.RequestBody;
// import org.springframework.web.bind.annotation.RequestMapping;
// import org.springframework.web.bind.annotation.RequestParam;
// import org.springframework.web.bind.annotation.RestController;

// @RestController
// @RequestMapping("/api/customers")
// @CrossOrigin(origins = "*")
// public class CustomerController {

// @Autowired
// private JdbcTemplate jdbcTemplate;

// // 1. 新增與更新客戶資料 (完美相容 SQL Server)
// @PostMapping("/add")
// public String addCustomer(@RequestBody Map<String, Object> data) {
// // 🌟 強固修正：同時檢查大寫 "modalId" 與小寫 "modalid"，徹底防範前後端名稱不一致
// String modalId = "";
// if (data.get("modalid") != null) {
// modalId = data.get("modalid").toString().trim();
// } else if (data.get("modalId") != null) {
// modalId = data.get("modalId").toString().trim();
// }

// System.out.println("====== 後端接收檢查 ======");
// System.out.println("提取出的客戶編號 modalId: [" + modalId + "]");

// // 如果沒有編號，直接回傳錯誤，不進行資料庫操作
// if (modalId.isEmpty()) {
// return "{\"status\": \"error\", \"message\": \"後端接收失敗：客戶編號 (modalid)
// 不能為空！\"}";
// }

// // <!-- 我自己修改的開始115，感謝協助 -->

// // 🌟 強固修正：處理貸款協助需求 (modalLoan) 轉為 SQL Server bit 相容格式
// Object rawLoan = data.get("modalloan");
// Integer loanBit = null; // 預設為 null
// if (rawLoan != null) {
// String loanStr = rawLoan.toString().trim();
// if ("1".equals(loanStr) || "true".equalsIgnoreCase(loanStr)) {
// loanBit = 1;
// } else if ("0".equals(loanStr) || "false".equalsIgnoreCase(loanStr)) {
// loanBit = 0;
// }
// }

// // 🌟 強固修正：處理是否需要舊換新 (modaltrade) 轉為 SQL Server bit 相容格式
// Object rawTrade = data.get("modaltrade");
// Integer tradeBit = null; // 預設為 null
// if (rawTrade != null) {
// String tradeStr = rawTrade.toString().trim();
// if ("1".equals(tradeStr) || "true".equalsIgnoreCase(tradeStr)) {
// tradeBit = 1;
// } else if ("0".equals(tradeStr) || "false".equalsIgnoreCase(tradeStr)) {
// tradeBit = 0;
// }
// }

// // <!-- 我自己修改的結束115 -->

// // 1. 先去 SQL Server 查詢這個 modalid 是否已經存在

// String checkSql = "SELECT COUNT(*) FROM customer_management WHERE
// UPPER(RTRIM(LTRIM(modalid))) = UPPER(?)";

// Integer count = jdbcTemplate.queryForObject(checkSql, Integer.class,
// modalId);
// System.out.println("資料庫中查到的重複筆數: " + count);

// // 🌟 雙重防線：後端攔截偏好車型與預算區間同時為空的情況
// String mCarModel = data.get("modalcarmodel") != null ?
// data.get("modalcarmodel").toString().trim() : "";
// String mBudget = data.get("modalbudget") != null ?
// data.get("modalbudget").toString().trim() : "";

// if (mCarModel.isEmpty() && mBudget.isEmpty()) {
// System.out.println("【後端拒絕】偏好車型與預算區間皆為空，拒絕寫入資料庫！");
// return "{\"status\": \"error\", \"message\":
// \"後端攔截：購車偏好的「偏好車型」與「預算區間」至少需填寫其中一項！\"}";
// }

// try {
// if (count != null && count > 0) {
// // === 2. 存在 ➡️ 執行更新 (UPDATE) ===
// System.out.println("檢查結果：編號已存在，執行 UPDATE 流程。");
// String updateSql = "UPDATE customer_management SET " +
// "modaldate = ?, modalstatus = ?, modalname = ?, modalemail = ?, modalphone =
// ?, " +
// "modalidentificationcard = ?, modalcustomertype = ?, modalcarmodel = ?,
// modalbudget = ?, " +
// "modalyear = ?, modalcolor = ?, modalpayment = ?, modalloan = ?, modaltrade =
// ?, " +
// "modalsource = ?, modalnote = ? " +
// "WHERE modalid = ?";

// jdbcTemplate.update(updateSql,
// data.get("modaldate"),
// data.get("modalstatus"),
// data.get("modalname"),
// data.get("modalemail"),
// data.get("modalphone"),
// data.get("modalidentificationcard"),
// data.get("modalcustomertype"),
// data.get("modalcarmodel"),
// data.get("modalbudget"),
// data.get("modalyear"),
// data.get("modalcolor"),
// data.get("modalpayment"),
// // <!-- 我自己修改的開始117，感謝協助 -->

// // data.get("modalloan"),
// // data.get("modaltrade"),

// loanBit, // 🌟 改用剛剛轉換好的安全 bit 變數
// tradeBit, // 🌟 改用剛剛轉換好的安全 bit 變數

// // <!-- 我自己修改的結束117 -->

// // data.get("modalsales"),
// data.get("modalsource"),
// data.get("modalnote"),
// modalId // 作為 WHERE 的條件
// );
// return "{\"status\": \"success\", \"message\": \"客戶資料已成功更新至 SQL Server
// 資料庫！\"}";
// } else {
// // === 3. 不存在 ➡️ 執行新增 (INSERT) === <!-- 我自己修改的開始107，感謝協助
// :刪除modalsales有關--><!--

// System.out.println("檢查結果：新編號，執行 INSERT 流程。");
// String insertSql = "INSERT INTO customer_management (modalid, modaldate,
// modalstatus, " +
// "modalname, modalemail, modalphone, modalidentificationcard,
// modalcustomertype, modalcarmodel, "
// +
// "modalbudget, modalyear, modalcolor, modalpayment, modalloan, modaltrade, " +
// "modalsource, modalnote, is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
// ?, ?, ?, ?, ?, ?, 0)";

// jdbcTemplate.update(insertSql,
// modalId,
// data.get("modaldate"),
// data.get("modalstatus"),
// data.get("modalname"),
// data.get("modalemail"),
// data.get("modalphone"),
// data.get("modalidentificationcard"),
// data.get("modalcustomertype"),
// data.get("modalcarmodel"),
// data.get("modalbudget"),
// data.get("modalyear"),
// data.get("modalcolor"),
// data.get("modalpayment"),
// // <!-- 我自己修改的開始116，感謝協助 -->

// // data.get("modalloan"),
// // data.get("modaltrade"),

// loanBit, // 🌟 改用剛剛轉換好的安全 bit 變數
// tradeBit, // 🌟 改用剛剛轉換好的安全 bit 變數

// // <!-- 我自己修改的結束116 -->

// // data.get("modalsales"),
// data.get("modalsource"),
// data.get("modalnote"));
// return "{\"status\": \"success\", \"message\": \"新客戶資料已成功新增至 SQL Server
// 資料庫！\"}";
// }
// } catch (Exception e) {
// e.printStackTrace();
// return "{\"status\": \"error\", \"message\": \"SQL 執行失敗: " + e.getMessage() +
// "\"}";
// }
// }

// // 2. 動態複合條件查詢（完美符合 Excel 的 10 種複合篩選邏輯）
// @GetMapping("/list")
// public List<Map<String, Object>> getCustomerList(
// @RequestParam(value = "keyword", required = false) String keyword,
// @RequestParam(value = "status", required = false) String status,
// @RequestParam(value = "startDate", required = false) String startDate,
// @RequestParam(value = "endDate", required = false) String endDate) {

// // 基本 SQL 語句（預設排除軟刪除）
// StringBuilder sql = new StringBuilder(
// "SELECT modalid, modaldate, modalstatus, modalname, modalemail, modalphone, "
// +
// "modalidentificationcard, modalcustomertype, modalcarmodel, modalbudget, " +
// "modalyear, modalcolor, modalpayment, modalloan, modaltrade, modalsales, " +
// "modalsource, modalnote " +
// "FROM customer_management " +
// "WHERE is_deleted = 0 ");

// java.util.List<Object> params = new java.util.ArrayList<>();

// // 💡 條件一：輸入框（姓名或聯絡電話）
// if (keyword != null && !keyword.trim().isEmpty()) {
// sql.append("AND (modalname LIKE ? OR modalphone LIKE ?) ");
// params.add("%" + keyword.trim() + "%");
// params.add("%" + keyword.trim() + "%");
// }

// // 💡 條件二：客戶狀態下拉選單
// if (status != null && !status.trim().isEmpty()) {
// sql.append("AND modalstatus = ? ");
// params.add(status.trim());
// }

// // 💡 條件三：起始日期與結束日期 (因為 SQL Server 資料庫中 modaldate 本身就是 date 型態，直接進行 BETWEEN
// 比較)
// if (startDate != null && !startDate.trim().isEmpty() &&
// endDate != null && !endDate.trim().isEmpty()) {
// sql.append(" AND modaldate BETWEEN ? AND ? ");
// params.add(startDate.trim());
// params.add(endDate.trim());
// }

// // 最後排序：依照客戶編號由小到大排列
// sql.append("ORDER BY modalid ASC");

// System.out.println("====== 執行複合搜尋 SQL ======");
// System.out.println("SQL: " + sql.toString());
// System.out.println("參數: " + params);

// return jdbcTemplate.queryForList(sql.toString(), params.toArray());
// }

// // 3. 軟刪除客戶 (修正關鍵：將 MySQL 的 NOW() 修改為 SQL Server 的 GETDATE())
// @PostMapping("/delete/{id}")
// public String deleteCustomer(@PathVariable String id) {
// String sql = "UPDATE customer_management SET is_deleted = 1, deleted_at =
// GETDATE() WHERE modalid = ?";
// try {
// int rows = jdbcTemplate.update(sql, id);
// if (rows > 0) {
// return "{\"status\": \"success\", \"message\": \"資料已移至資源回收桶（軟刪除）！\"}";
// } else {
// return "{\"status\": \"error\", \"message\": \"找不到該客戶編號。\"}";
// }
// } catch (Exception e) {
// return "{\"status\": \"error\", \"message\": \"" + e.getMessage() + "\"}";
// }
// }

// // 4. 匯出客戶資料至 Excel 格式 (完美相容 SQL Server)
// @GetMapping("/export")
// public void exportCustomerToExcel(
// @RequestParam(value = "keyword", required = false) String keyword,
// @RequestParam(value = "status", required = false) String status,
// @RequestParam(value = "startDate", required = false) String startDate,
// @RequestParam(value = "endDate", required = false) String endDate,
// jakarta.servlet.http.HttpServletResponse response) throws java.io.IOException
// {

// // 1. 設定瀏覽器下載標頭
// response.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
// response.setHeader("Content-Disposition", "attachment;
// filename=customer_export.xlsx");

// // 2. 複用複合查詢邏輯
// StringBuilder sql = new StringBuilder(
// "SELECT modalid, modaldate, modalstatus, modalname, modalemail, modalphone, "
// +
// "modalidentificationcard, modalcustomertype, modalcarmodel, modalbudget, " +
// "modalyear, modalcolor, modalpayment, modalloan, modaltrade, modalsales, " +
// "modalsource, modalnote " +
// "FROM customer_management " +
// "WHERE is_deleted = 0 ");

// java.util.List<Object> params = new java.util.ArrayList<>();

// if (keyword != null && !keyword.trim().isEmpty()) {
// sql.append("AND (modalname LIKE ? OR modalphone LIKE ?) ");
// params.add("%" + keyword.trim() + "%");
// params.add("%" + keyword.trim() + "%");
// }

// // 💡 條件二：客戶狀態下拉選單
// if (status != null && !status.trim().isEmpty()) {
// sql.append("AND modalstatus = ? ");
// params.add(status.trim());
// }

// // 💡 條件三：起始日期與結束日期
// if (startDate != null && !startDate.trim().isEmpty() &&
// endDate != null && !endDate.trim().isEmpty()) {
// sql.append(" AND modaldate BETWEEN ? AND ? ");
// params.add(startDate.trim());
// params.add(endDate.trim());
// }

// // 加上排序規則
// sql.append("ORDER BY modalid ASC");

// // 執行查詢拿到資料庫資料
// java.util.List<java.util.Map<String, Object>> list =
// jdbcTemplate.queryForList(sql.toString(),
// params.toArray());

// // 3. 開始建立 Excel 檔案
// org.apache.poi.ss.usermodel.Workbook workbook = new
// org.apache.poi.xssf.usermodel.XSSFWorkbook();
// org.apache.poi.ss.usermodel.Sheet sheet = workbook.createSheet("客戶資料列表");

// // 🌟 修正重點：補上 Java 陣列宣告必要的中括號 []

// String[] headers = { "客戶編號", "建立日期", "客戶狀態", "客戶姓名", "客戶類別", "電子郵件", "聯絡電話",
// "身份證字號", "車型愛好", "預算區間", "出廠年份",
// "顏色偏好", "付款方式", "貸款需求", "舊車換新", "客戶來源", "備註" };
// String[] keys = { "modalid", "modaldate", "modalstatus", "modalname",
// "modalcustomertype", "modalemail",
// "modalphone", "modalidentificationcard", "modalcarmodel", "modalbudget",
// "modalyear", "modalcolor",
// "modalpayment", "modalloan", "modaltrade", "modalsource", "modalnote" };

// // 4. 寫入標題列 (Row 0)
// org.apache.poi.ss.usermodel.Row headerRow = sheet.createRow(0);
// for (int i = 0; i < headers.length; i++) {
// // 🌟 修正重點：將原本錯誤的 headers(i) 改回陣列標準中括號 headers[i]
// headerRow.createCell(i).setCellValue(headers[i]);
// }

// // 5. 寫入資料列 (從 Row 1 開始)
// int rowNum = 1;
// for (java.util.Map<String, Object> rowData : list) {
// org.apache.poi.ss.usermodel.Row row = sheet.createRow(rowNum++);
// for (int i = 0; i < keys.length; i++) {
// // 🌟 修正重點：將原本錯誤的 keys(i) 改回陣列標準中括號 keys[i]
// Object value = rowData.get(keys[i]);
// row.createCell(i).setCellValue(value != null ? value.toString() : "");
// }
// }

// // 6. 自動調整每一欄的寬度（擴大中文字型安全邊距）
// for (int i = 0; i < headers.length; i++) {
// sheet.autoSizeColumn(i);
// int currentWidth = sheet.getColumnWidth(i);
// sheet.setColumnWidth(i, currentWidth + 2500);
// }

// // 7. 輸出檔案並關閉資源
// workbook.write(response.getOutputStream());
// workbook.close();
// }
// }

// package com.example.termproject.controller;

// import java.util.List;
// import java.util.Map;

// import org.springframework.beans.factory.annotation.Autowired;
// import org.springframework.jdbc.core.JdbcTemplate;
// import org.springframework.web.bind.annotation.GetMapping;
// import org.springframework.web.bind.annotation.PathVariable;
// import org.springframework.web.bind.annotation.PostMapping;
// import org.springframework.web.bind.annotation.RequestBody;
// import org.springframework.web.bind.annotation.RequestParam;

// // @RestController
// // @RequestMapping("/api/customers")
// // @CrossOrigin(origins = "*")
// public class CustomerController {

// @Autowired
// private JdbcTemplate jdbcTemplate;

// @PostMapping("/add")
// public String addCustomer(@RequestBody Map<String, Object> data) {
// // 🌟 強固修正：同時檢查大寫 "modalId" 與小寫 "modalid"，徹底防範前後端名稱不一致
// String modalId = "";
// if (data.get("modalid") != null) {
// modalId = data.get("modalid").toString().trim();
// } else if (data.get("modalId") != null) {
// modalId = data.get("modalId").toString().trim();
// }

// System.out.println("====== 後端接收檢查 ======");
// System.out.println("提取出的客戶編號 modalId: [" + modalId + "]");

// // 如果沒有編號，直接回傳錯誤，不進行資料庫操作
// if (modalId.isEmpty()) {
// return "{\"status\": \"error\", \"message\": \"後端接收失敗：客戶編號 (modalid)
// 不能為空！\"}";
// }

// // 1. 先去資料庫查詢這個 modalid 是否已經存在
// String checkSql = "SELECT COUNT(*) FROM customer_management WHERE modalid =
// ?";
// Integer count = jdbcTemplate.queryForObject(checkSql, Integer.class,
// modalId);
// System.out.println("資料庫中查到的重複筆數: " + count);

// try {
// if (count != null && count > 0) {
// // === 2. 存在 ➡️ 執行更新 (UPDATE) ===
// System.out.println("檢查結果：編號已存在，執行 UPDATE 流程。");
// String updateSql = "UPDATE customer_management SET " +
// "modaldate = ?, modalstatus = ?, modalname = ?, modalemail = ?, modalphone =
// ?, " +
// "modalidentificationcard = ?, modalcustomertype = ?, modalcarmodel = ?,
// modalbudget = ?, " +
// "modalyear = ?, modalcolor = ?, modalpayment = ?, modalloan = ?, modaltrade =
// ?, " +
// "modalsales = ?, modalsource = ?, modalnote = ? " +
// "WHERE modalid = ?";

// jdbcTemplate.update(updateSql,
// data.get("modaldate"),
// data.get("modalstatus"),
// data.get("modalname"),
// data.get("modalemail"),
// data.get("modalphone"),
// data.get("modalidentificationcard"),
// data.get("modalcustomertype"),
// data.get("modalcarmodel"),
// data.get("modalbudget"),
// data.get("modalyear"),
// data.get("modalcolor"),
// data.get("modalpayment"),
// data.get("modalloan"),
// data.get("modaltrade"),
// data.get("modalsales"),
// data.get("modalsource"),
// data.get("modalnote"),
// modalId // 作為 WHERE 的條件
// );
// return "{\"status\": \"success\", \"message\": \"客戶資料已成功更新至 MAMP 資料庫！\"}";

// } else {
// // === 3. 不存在 ➡️ 執行新增 (INSERT) ===
// System.out.println("檢查結果：新編號，執行 INSERT 流程。");
// String insertSql = "INSERT INTO customer_management (modalid, modaldate,
// modalstatus, " +
// "modalname, modalemail, modalphone, modalidentificationcard,
// modalcustomertype, modalcarmodel, "
// +
// "modalbudget, modalyear, modalcolor, modalpayment, modalloan, modaltrade,
// modalsales, " +
// "modalsource, modalnote, is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
// ?, ?, ?, ?, ?, ?, ?, 0)";

// jdbcTemplate.update(insertSql,
// modalId,
// data.get("modaldate"),
// data.get("modalstatus"),
// data.get("modalname"),
// data.get("modalemail"),
// data.get("modalphone"),
// data.get("modalidentificationcard"),
// data.get("modalcustomertype"),
// data.get("modalcarmodel"),
// data.get("modalbudget"),
// data.get("modalyear"),
// data.get("modalcolor"),
// data.get("modalpayment"),
// data.get("modalloan"),
// data.get("modaltrade"),
// data.get("modalsales"),
// data.get("modalsource"),
// data.get("modalnote"));
// return "{\"status\": \"success\", \"message\": \"新客戶資料已成功新增至 MAMP 資料庫！\"}";
// }
// } catch (Exception e) {
// e.printStackTrace();
// return "{\"status\": \"error\", \"message\": \"SQL執行失敗: " + e.getMessage() +
// "\"}";
// }
// }

// // 2. 動態複合條件查詢（完美符合 Excel 的 10 種複合篩選邏輯）
// @GetMapping("/list")
// public List<Map<String, Object>> getCustomerList(
// @RequestParam(value = "keyword", required = false) String keyword,
// @RequestParam(value = "status", required = false) String status,
// @RequestParam(value = "startDate", required = false) String startDate,
// @RequestParam(value = "endDate", required = false) String endDate) {

// // 基本 SQL 語句（預設排除軟刪除）
// StringBuilder sql = new StringBuilder(
// "SELECT modalid, modaldate, modalstatus, modalname, modalemail, modalphone, "
// +
// "modalidentificationcard, modalcustomertype, modalcarmodel, modalbudget, " +
// "modalyear, modalcolor, modalpayment, modalloan, modaltrade, modalsales, " +
// "modalsource, modalnote " +
// "FROM customer_management " +
// "WHERE is_deleted = 0 ");

// // 用來動態存放 SQL 參數的陣列
// java.util.List<Object> params = new java.util.ArrayList<>();

// // 💡 條件一：輸入框（姓名或聯絡電話）
// if (keyword != null && !keyword.trim().isEmpty()) {
// // 使用 LIKE 進行模糊查詢，同時比對姓名或電話
// sql.append("AND (modalname LIKE ? OR modalphone LIKE ?) ");
// params.add("%" + keyword.trim() + "%");
// params.add("%" + keyword.trim() + "%");
// }

// // 💡 條件二：客戶狀態下拉選單
// if (status != null && !status.trim().isEmpty()) {
// sql.append("AND modalstatus = ? ");
// params.add(status.trim());
// }

// // 條件三：起始日期與結束日期 (必須同時填寫才生效)
// if (startDate != null && !startDate.trim().isEmpty() && endDate != null &&
// !endDate.trim().isEmpty()) {
// // 💡 終極修正：直接用 SUBSTRING 強制切出 'YYYY-MM-DD' 前10個字，徹底無視任何隱藏空格或斜線
// sql.append(" AND SUBSTRING(REPLACE(modaldate, '/', '-'), 1, 10) BETWEEN ? AND
// ? ");
// params.add(startDate.trim().replace("/", "-")); // 前端如果是斜線，Java 幫它轉成橫線
// params.add(endDate.trim().replace("/", "-"));
// }

// // 最後加上您指定的排序：依照客戶編號由小到大排列
// sql.append("ORDER BY modalid ASC");

// System.out.println("====== 執行複合搜尋 SQL ======");
// System.out.println("SQL: " + sql.toString());
// System.out.println("參數: " + params);

// // 執行查詢並回傳結果
// return jdbcTemplate.queryForList(sql.toString(), params.toArray());
// }

// // 3. 軟刪除客戶
// @PostMapping("/delete/{id}")
// public String deleteCustomer(@PathVariable String id) {
// String sql = "UPDATE customer_management SET is_deleted = 1, deleted_at =
// NOW() WHERE modalid = ?";
// try {
// int rows = jdbcTemplate.update(sql, id);
// if (rows > 0) {
// return "{\"status\": \"success\", \"message\": \"資料已移至資源回收桶（軟刪除）！\"}";
// } else {
// return "{\"status\": \"error\", \"message\": \"找不到該客戶編號。\"}";
// }
// } catch (Exception e) {
// return "{\"status\": \"error\", \"message\": \"" + e.getMessage() + "\"}";
// }
// }
// }
