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

       

        // 🌟 核心防線：配合前端隱藏狀態，後端進行安全控制
        Integer statusId = 1;

        myCheckSql = "SELECT COUNT(*) FROM customers WHERE UPPER(RTRIM(LTRIM(customer_id))) = UPPER(?)";
        myCount = jdbcTemplate.queryForObject(myCheckSql, Integer.class, customerId);

        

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

       

        else {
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



        // 補回被刪除的變數提取
        Object rawTrade = data.get("customer_trade_in_required");

        // 強固型態轉換：直接將 1 或 true 轉為 Java Standard Boolean，完美寫入 SQL Server bit 欄位
        Boolean loanBit = rawLoan != null
                && ("1".equals(rawLoan.toString()) || "true".equalsIgnoreCase(rawLoan.toString()));
        Boolean tradeBit = rawTrade != null
                && ("1".equals(rawTrade.toString()) || "true".equalsIgnoreCase(rawTrade.toString()));

    
        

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
                        "customer_budget_min = ?, customer_budget_max = ?, " +
                        "customer_preferred_year_from = ?, customer_preferred_year_to = ?, " +
                        "customer_preferred_color = ?, customer_payment_method = ?, " +
                        "customer_loan_assistance_required = ?, customer_trade_in_required = ?, " +
                        "source_id = ?, customer_note = ?, updated_at = GETDATE() " +
                        "WHERE customer_id = ?";

                jdbcTemplate.update(updateSql,
                        statusId, // 1. customer_status_id
                        data.get("customer_name"), // 2. customer_name
                        data.get("customer_email"), // 3. customer_email
                        data.get("customer_phone"), // 4. customer_phone
                        data.get("customer_national_id"), // 5. customer_national_id
                        data.get("customer_type"), // 6. customer_type
                        data.get("customer_preferred_model"), // 7. customer_preferred_model
                        budgetMin, // 8. customer_budget_min
                        budgetMax, // 9. customer_budget_max
                        yearFrom, // 10. customer_preferred_year_from
                        yearTo, // 11. customer_preferred_year_to
                        data.get("customer_preferred_color"), // 12. customer_preferred_color
                        data.get("customer_payment_method"), // 13. customer_payment_method
                        loanBit, // 14. customer_loan_assistance_required (Integer 0或1)
                        tradeBit, // 15. customer_trade_in_required (Integer 0或1)
                        sourceId, // 16. source_id
                        data.get("customer_note"), // 17. customer_note
                        customerId // 18. WHERE customer_id
                );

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
                        "customer_trade_in_required, source_id, customer_note, customer_created_at, customer_is_deleted) " +  //174
                        "VALUES (?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, GETDATE(), 0)";

                jdbcTemplate.update(insertSql,
                        customerId, // 1. customer_id
                        statusId, // 2. customer_status_id
                        data.get("customer_name"), // 3. customer_name
                        data.get("customer_email"), // 4. customer_email
                        data.get("customer_phone"), // 5. customer_phone
                        data.get("customer_national_id"), // 6. customer_national_id
                        data.get("customer_type"), // 7. customer_type
                        data.get("customer_preferred_model"), // 8. customer_preferred_model
                        budgetMin, // 9. customer_budget_min
                        budgetMax, // 10. customer_budget_max
                        yearFrom, // 11. customer_preferred_year_from
                        yearTo, // 12. customer_preferred_year_to
                        data.get("customer_preferred_color"), // 13. customer_preferred_color
                        data.get("customer_payment_method"), // 14. customer_payment_method
                        loanBit, // 15. customer_loan_assistance_required (Integer 0或1)
                        tradeBit, // 16. customer_trade_in_required (Integer 0或1)
                        sourceId, // 17. source_id
                        data.get("customer_note") // 18. customer_note
                );

                return "{\"status\": \"success\", \"message\": \"新客戶資料已成功寫入新資料表！\"}";
            }
        } catch (Exception e) {
            e.printStackTrace();
            return "{\"status\": \"error\", \"message\": \"新資料表執行失敗: " + e.getMessage() + "\"}";
        }
    } // 閉合 addCustomer 方法


// 158




    // // 2. 動態複合條件查詢 (防爆安全版：完美對齊新 customers 表)
    // @GetMapping("/list")
    // public List<Map<String, Object>> getCustomerList(
    //         @RequestParam(value = "keyword", required = false) String keyword,
    //         @RequestParam(value = "status", required = false) String status,
    //         @RequestParam(value = "startDate", required = false) String startDate,
    //         @RequestParam(value = "endDate", required = false) String endDate) {
    //     System.out.println("====== 後端接收動態複合查詢 ======");
    //     StringBuilder sql = new StringBuilder("SELECT * FROM customers WHERE is_deleted = 0 ");
    //     List<Object> params = new java.util.ArrayList<>();
    //     if (keyword != null && !keyword.trim().isEmpty()) {
    //         sql.append("AND (customer_name LIKE ? OR customer_phone LIKE ?) ");
    //         params.add("%" + keyword.trim() + "%");
    //         params.add("%" + keyword.trim() + "%");
    //     }
    //     if (status != null && !status.trim().isEmpty() && !"客戶狀態".equals(status.trim())) {
    //         sql.append("AND customer_status_id = ? ");
    //         params.add(status.trim());
    //     }
    //     if (startDate != null && !startDate.trim().isEmpty() && endDate != null && !endDate.trim().isEmpty()) {
    //         sql.append("AND customer_created_at BETWEEN ? AND ? ");
    //         params.add(startDate.trim());
    //         params.add(endDate.trim());
    //     }
    //     sql.append("ORDER BY customer_id ASC");
    //     return jdbcTemplate.queryForList(sql.toString(), params.toArray());
    // }


// 163
// // 2. 動態複合條件查詢 (徹底解決 400 錯誤與參數遺失的安全防爆版)
//     @GetMapping("/list")
//     public List<Map<String, Object>> getCustomerList(
//         @RequestParam Map<String, String> requestParams) {
        
//         System.out.println("====== 後端接收動態複合查詢 ======");
//         System.out.println("前端傳入的原始參數為: " + requestParams);

//         // 安全提取參數，如果前端沒傳，就自動給 null 或空字串
//         String keyword = requestParams.get("keyword");
//         String status = requestParams.get("status");
//         String startDate = requestParams.get("startDate");
//         String endDate = requestParams.get("endDate");

//         StringBuilder sql = new StringBuilder("SELECT * FROM customers WHERE is_deleted = 0 ");
//         List<Object> params = new java.util.ArrayList<>();

//         // 只有當欄位真的有值且不是空字串時，才拼接 SQL 條件
//         if (keyword != null && !keyword.trim().isEmpty()) {
//             sql.append("AND (customer_name LIKE ? OR customer_phone LIKE ?) ");
//             params.add("%" + keyword.trim() + "%");
//             params.add("%" + keyword.trim() + "%");
//         }

//         if (status != null && !status.trim().isEmpty() && !"客戶狀態".equals(status.trim())) {
//             sql.append("AND customer_status_id = ? ");
//             params.add(status.trim());
//         }

//         if (startDate != null && !startDate.trim().isEmpty() && endDate != null && !endDate.trim().isEmpty()) {
//             sql.append("AND customer_created_at BETWEEN ? AND ? ");
//             params.add(startDate.trim());
//             params.add(endDate.trim());
//         }

//         sql.append("ORDER BY customer_id ASC");
//         return jdbcTemplate.queryForList(sql.toString(), params.toArray());
//     }





// ✨ 請直接貼上這段程式碼，完美取代您目前 Java 檔案中反白的所有內容：

  @GetMapping("/list")
    public List<Map<String, Object>> getCustomerList(@RequestParam Map<String, String> requestParams) {
        System.out.println("====== 後端接收動態複合查詢 ======");
        
        // 1. 安全提取各項搜尋參數，若為 null 則自動轉為空字串，防止 .trim() 爆炸
        String keyword = requestParams.get("keyword") != null ? requestParams.get("keyword").trim() : "";
        String status = requestParams.get("status") != null ? requestParams.get("status").trim() : "";
        String startDate = requestParams.get("startDate") != null ? requestParams.get("startDate").trim() : "";
        String endDate = requestParams.get("endDate") != null ? requestParams.get("endDate").trim() : "";

        // 2. 基本查詢句式
        StringBuilder sql = new StringBuilder("SELECT * FROM customers WHERE customer_is_deleted = 0 ");//173
        List<Object> params = new java.util.ArrayList<>();

        // 3. 關鍵字複合查詢（姓名、電話）
        if (!keyword.isEmpty()) {
            sql.append("AND (customer_name LIKE ? OR customer_phone LIKE ?) ");
            params.add("%" + keyword + "%");
            params.add("%" + keyword + "%");
        }

        // 4. 狀態代碼精準查詢
        if (!status.isEmpty() && !"客戶狀態".equals(status)) {
            try {
                sql.append("AND customer_status_id = ? ");
                params.add(Integer.parseInt(status)); 
            } catch (NumberFormatException e) {
                System.out.println("【警告】收到非數字的狀態參數: " + status);
            }
        }

        // 5. 日期區間強固檢查
        if (!startDate.isEmpty() && !endDate.isEmpty()) {
            sql.append("AND customer_created_at BETWEEN ? AND ? ");
            params.add(startDate + " 00:00:00"); 
            params.add(endDate + " 23:59:59");   
        }

        // 6. 排序規則
        sql.append("ORDER BY customer_id ASC");
        
        System.out.println("【執行 SQL 驗證】: " + sql.toString());
        return jdbcTemplate.queryForList(sql.toString(), params.toArray());
    }

// /163

// /158

    // 3. 軟刪除客戶
    @PostMapping("/delete/{id}")
    public String deleteCustomer(@PathVariable String id) {
        String sql = "UPDATE customers SET customer_is_deleted = 1 WHERE customer_id = ?";//175
        try {
            jdbcTemplate.update(sql, id);
            return "{\"status\": \"success\", \"message\": \"資料已移至回收桶！\"}";
        } catch (Exception e) {
            return "{\"status\": \"error\", \"message\": \"" + e.getMessage() + "\"}";
        }
    }

    // 4. 匯出客戶資料至 Excel 格式
    @GetMapping("/export")
    public void exportCustomerToExcel(
            @RequestParam(value = "keyword", required = false) String keyword,
            @RequestParam(value = "status", required = false) String status,
            @RequestParam(value = "startDate", required = false) String startDate,
            @RequestParam(value = "endDate", required = false) String endDate,
            jakarta.servlet.http.HttpServletResponse response) throws java.io.IOException {
        response.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
        response.setHeader("Content-Disposition", "attachment; filename=customer_export.xlsx");
        StringBuilder sql = new StringBuilder("SELECT * FROM customers WHERE customer_is_deleted = 0 ");//176
        List<Object> params = new java.util.ArrayList<>();
        if (keyword != null && !keyword.trim().isEmpty()) {
            sql.append("AND (customer_name LIKE ? OR customer_phone LIKE ?) ");
            params.add("%" + keyword.trim() + "%");
            params.add("%" + keyword.trim() + "%");
        }
        sql.append("ORDER BY customer_id ASC");
        List<Map<String, Object>> list = jdbcTemplate.queryForList(sql.toString(), params.toArray());
        org.apache.poi.ss.usermodel.Workbook workbook = new org.apache.poi.xssf.usermodel.XSSFWorkbook();
        org.apache.poi.ss.usermodel.Sheet sheet = workbook.createSheet("客戶資料列表");

        String[] headers = { "客戶編號", "建立日期", "客戶狀態 ID", "客戶姓名", "電子郵件", "聯絡電話", "身份證字號", "車型愛好", "最低預算", "最高預算", "年份從",
                "年份至", "顏色偏好", "偏好付款方式", "貸款需求", "舊車換新", "客戶來源 ID", "備註" };
        String[] keys = { "customer_id", "customer_created_at", "customer_status_id", "customer_name", "customer_email",
                "customer_phone", "customer_national_id", "customer_preferred_model", "customer_budget_min",
                "customer_budget_max", "customer_preferred_year_from", "customer_preferred_year_to",
                "customer_preferred_color", "customer_payment_method", "customer_loan_assistance_required",
                "customer_trade_in_required", "source_id", "customer_note" };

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
} // 閉合 CustomerController 類別
