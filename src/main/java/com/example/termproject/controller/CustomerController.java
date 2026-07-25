package com.example.termproject.controller;

import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;//252

import com.example.termproject.entity.Customer;
import com.example.termproject.service.CustomerService;

@RestController
@RequestMapping("/api/customers")
@CrossOrigin(origins = "*")
public class CustomerController {

    @Autowired
    private CustomerService customerService;
    // 253
    @Autowired
    private JdbcTemplate jdbcTemplate;

    // /253
    @PostMapping("/add")
    public String addCustomer(@RequestBody Map<String, Object> data) {
        return customerService.saveCustomer(data);
    }

    // 248
    @GetMapping("/next-id")
    public Map<String, String> getNextCustomerId() {
        String nextId = customerService.generateNextCustomerId();
        return Map.of("nextId", nextId);
    }
    // /248
    // 236
    // @GetMapping("/list")
    // public List<Customer> getCustomerList(@RequestParam Map<String, String>
    // requestParams) {
    // System.out.println("【DEBUG】收到客戶清單查詢請求，參數：" + requestParams);// 235
    // String keyword = requestParams.get("keyword") != null ?
    // requestParams.get("keyword").trim() : "";
    // String status = requestParams.get("status") != null ?
    // requestParams.get("status").trim() : "";
    // String startDate = requestParams.get("startDate") != null ?
    // requestParams.get("startDate").trim() : "";
    // String endDate = requestParams.get("endDate") != null ?
    // requestParams.get("endDate").trim() : "";

    // if ("客戶狀態".equals(status)) {
    // status = "";
    // }
    // return customerService.getCustomerList(keyword, status, startDate, endDate);
    // }
    @GetMapping("/list")
    public List<Customer> getCustomerList(@RequestParam Map<String, String> requestParams) {
        // System.out.println("【DEBUG】收到客戶清單查詢請求，參數：" + requestParams);//237
        try {
            String keyword = requestParams.get("keyword") != null ? requestParams.get("keyword").trim() : "";
            String status = requestParams.get("status") != null ? requestParams.get("status").trim() : "";
            String startDate = requestParams.get("startDate") != null ? requestParams.get("startDate").trim() : "";
            String endDate = requestParams.get("endDate") != null ? requestParams.get("endDate").trim() : "";

            if ("客戶狀態".equals(status) || "銷售狀態".equals(status)) {
                status = "";
            }
            return customerService.getCustomerList(keyword, status, startDate, endDate);
        } catch (Exception e) {
            System.out.println("【DEBUG-ERROR】查詢客戶清單發生例外：");
            e.printStackTrace();
            throw e;
        }
    }

    // 236
    @PostMapping("/delete/{id}")
    public String deleteCustomer(@PathVariable String id) {
        return customerService.softDeleteCustomer(id);
    }
    // 251
    // @GetMapping("/export")
    // public void exportCustomerToExcel(
    // @RequestParam(value = "keyword", required = false) String keyword,
    // @RequestParam(value = "status", required = false) String status,
    // @RequestParam(value = "startDate", required = false) String startDate,
    // @RequestParam(value = "endDate", required = false) String endDate,
    // jakarta.servlet.http.HttpServletResponse response) throws java.io.IOException
    // {

    // response.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
    // response.setHeader("Content-Disposition",
    // "attachment;filename=customer_export.xlsx");

    // // 與原本邏輯一致：匯出僅套用關鍵字篩選
    // List<Customer> list = customerService.getCustomerList(keyword, "", "", "");

    // org.apache.poi.ss.usermodel.Workbook workbook = new
    // org.apache.poi.xssf.usermodel.XSSFWorkbook();
    // org.apache.poi.ss.usermodel.Sheet sheet = workbook.createSheet("客戶資料列表");

    // String[] headers = { "客戶編號", "建立日期", "客戶狀態 ID", "客戶姓名", "電子郵件", "聯絡電話",
    // "身份證字號",
    // "車型愛好", "最低預算", "最高預算", "年份從", "年份至", "顏色偏好", "偏好付款方式",
    // "貸款需求", "舊車換新", "客戶來源 ID", "備註" };

    // org.apache.poi.ss.usermodel.Row headerRow = sheet.createRow(0);
    // for (int i = 0; i < headers.length; i++) {
    // headerRow.createCell(i).setCellValue(headers[i]);
    // }

    // int rowNum = 1;
    // for (Customer c : list) {
    // org.apache.poi.ss.usermodel.Row row = sheet.createRow(rowNum++);
    // row.createCell(0).setCellValue(safe(c.getCustomer_id()));
    // row.createCell(1)
    // .setCellValue(c.getCustomer_created_at() != null ?
    // c.getCustomer_created_at().toString() : "");
    // row.createCell(2)
    // .setCellValue(c.getCustomer_status_id() != null ?
    // c.getCustomer_status_id().toString() : "");
    // row.createCell(3).setCellValue(safe(c.getCustomer_name()));
    // row.createCell(4).setCellValue(safe(c.getCustomer_email()));
    // row.createCell(5).setCellValue(safe(c.getCustomer_phone()));
    // row.createCell(6).setCellValue(safe(c.getCustomer_national_id()));
    // row.createCell(7).setCellValue(safe(c.getCustomer_preferred_model()));
    // row.createCell(8)
    // .setCellValue(c.getCustomer_budget_min() != null ?
    // c.getCustomer_budget_min().toString() : "");
    // row.createCell(9)
    // .setCellValue(c.getCustomer_budget_max() != null ?
    // c.getCustomer_budget_max().toString() : "");
    // row.createCell(10).setCellValue(
    // c.getCustomer_preferred_year_from() != null ?
    // c.getCustomer_preferred_year_from().toString() : "");
    // row.createCell(11).setCellValue(
    // c.getCustomer_preferred_year_to() != null ?
    // c.getCustomer_preferred_year_to().toString() : "");
    // row.createCell(12).setCellValue(safe(c.getCustomer_preferred_color()));
    // row.createCell(13).setCellValue(safe(c.getCustomer_payment_method()));
    // row.createCell(14)
    // .setCellValue(c.getCustomer_loan_assistance_required() != null
    // ? c.getCustomer_loan_assistance_required().toString()
    // : "");
    // row.createCell(15).setCellValue(
    // c.getCustomer_trade_in_required() != null ?
    // c.getCustomer_trade_in_required().toString() : "");
    // row.createCell(16).setCellValue(c.getSource_id() != null ?
    // c.getSource_id().toString() : "");
    // row.createCell(17).setCellValue(safe(c.getCustomer_note()));
    // }

    // for (int i = 0; i < headers.length; i++) {
    // sheet.autoSizeColumn(i);
    // int currentWidth = sheet.getColumnWidth(i);
    // sheet.setColumnWidth(i, currentWidth + 2500);
    // }

    // workbook.write(response.getOutputStream());
    // workbook.close();
    // }

    // private String safe(String value) {
    // return value != null ? value : "";
    // }
    // }

    @GetMapping("/export")
    public void exportCustomerToExcel(
            @RequestParam(value = "keyword", required = false) String keyword,
            @RequestParam(value = "status", required = false) String status,
            @RequestParam(value = "startDate", required = false) String startDate,
            @RequestParam(value = "endDate", required = false) String endDate,
            jakarta.servlet.http.HttpServletResponse response) throws java.io.IOException {

        response.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
        response.setHeader("Content-Disposition", "attachment; filename=customer_export.xlsx");

        // === 與 /list 完全同步的查詢邏輯，確保匯出結果跟畫面表格一致 ===
        // 261
        // StringBuilder sql = new StringBuilder(
        // "SELECT c.* " +
        // "FROM customers c " +
        // "LEFT JOIN ( " +
        // " SELECT customer_id, order_status, " +
        // " ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY created_at DESC) AS rn
        // " +
        // " FROM orders " +
        // " WHERE order_status <> 'CANCELLED' " +
        // ") o ON o.customer_id = c.customer_id AND o.rn = 1 " +
        // "LEFT JOIN ( " +
        // " SELECT customer_id, stage_code, " +
        // " ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY created_at DESC) AS rn
        // " +
        // " FROM sales_opportunities " +
        // ") so ON so.customer_id = c.customer_id AND so.rn = 1 " +
        // "WHERE c.customer_is_deleted = 0 " +
        // " AND ( " +
        // " o.order_status IS NOT NULL " +
        // " OR so.stage_code IN
        // ('assignedCustomer','requirementConfirmed','storeExperienceCompleted','quotationSent')
        // "
        // +
        // " ) ");

        // List<Object> params = new java.util.ArrayList<>();

        // if (keyword != null && !keyword.trim().isEmpty()) {
        // sql.append("AND (c.customer_name LIKE ? OR c.customer_phone LIKE ?) ");
        // params.add("%" + keyword.trim() + "%");
        // params.add("%" + keyword.trim() + "%");
        // }

        // if (startDate != null && !startDate.trim().isEmpty()
        // && endDate != null && !endDate.trim().isEmpty()) {
        // sql.append("AND c.customer_created_at BETWEEN ? AND ? ");
        // params.add(startDate.trim() + " 00:00:00");
        // params.add(endDate.trim() + " 23:59:59");
        // }

        // if (status != null && !status.trim().isEmpty() &&
        // !"客戶狀態".equals(status.trim())) {
        // Integer statusIdFilter = null;
        // String s = status.trim();
        // if ("待分配業務".equals(s))
        // statusIdFilter = 1;
        // else if ("需求已確認".equals(s))
        // statusIdFilter = 2;
        // else if ("已到店體驗".equals(s))
        // statusIdFilter = 3;
        // else if ("報價已送出".equals(s))
        // statusIdFilter = 4;
        // else if ("合約已簽署".equals(s))
        // statusIdFilter = 5;
        // else if ("交易已完成".equals(s))
        // statusIdFilter = 6;

        // if (statusIdFilter != null) {
        // sql.append("AND c.customer_status_id = ? ");
        // params.add(statusIdFilter);
        // }
        // }
        StringBuilder sql = new StringBuilder(
                        "SELECT c.*, " +
                        "  CASE " +
                        "    WHEN EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id) THEN N'進入合約程序' " +
                        "    WHEN so.stage_code IN ('contractSigned', 'dealCompleted') THEN N'進入合約程序' " +
                        "    WHEN so.stage_code = 'requirementConfirmed' THEN N'需求已確認' " +
                        "    WHEN so.stage_code = 'storeExperienceCompleted' THEN N'已到店體驗' " +
                        "    WHEN so.stage_code = 'quotationSent' THEN N'報價已送出' " +
                        "    WHEN so.stage_code = 'assignedCustomer' THEN N'已分配客戶' " +
                        "    WHEN EXISTS (SELECT 1 FROM customer_assignments ca WHERE ca.customer_id = c.customer_id AND ca.is_current = 1) " +
                        "      OR c.assigned_salesperson_id IS NOT NULL THEN N'已分配客戶' " +
                        "    ELSE N'待分配業務' " +
                        "  END AS display_status " +
                        "FROM customers c " +
                        "LEFT JOIN ( " +
                        "    SELECT customer_id, stage_code, " +
                        "           ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY created_at DESC) AS rn " +
                        "    FROM sales_opportunities " +
                        ") so ON so.customer_id = c.customer_id AND so.rn = 1 " +
                        "WHERE c.customer_is_deleted = 0 ");

        List<Object> params = new java.util.ArrayList<>();

        if (keyword != null && !keyword.trim().isEmpty()) {
            sql.append("AND (c.customer_name LIKE ? OR c.customer_phone LIKE ?) ");
            params.add("%" + keyword.trim() + "%");
            params.add("%" + keyword.trim() + "%");
        }

        if (startDate != null && !startDate.trim().isEmpty()
                && endDate != null && !endDate.trim().isEmpty()) {
            sql.append("AND c.customer_created_at BETWEEN ? AND ? ");
            params.add(startDate.trim() + " 00:00:00");
            params.add(endDate.trim() + " 23:59:59");
        }

        if (status != null && !status.trim().isEmpty()
                && !"客戶狀態".equals(status.trim()) && !"銷售狀態".equals(status.trim())) {
            sql.append("AND ( CASE " +
                    "    WHEN EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id) THEN N'進入合約程序' " +
                    "    WHEN so.stage_code IN ('contractSigned', 'dealCompleted') THEN N'進入合約程序' " +
                    "    WHEN so.stage_code = 'requirementConfirmed' THEN N'需求已確認' " +
                    "    WHEN so.stage_code = 'storeExperienceCompleted' THEN N'已到店體驗' " +
                    "    WHEN so.stage_code = 'quotationSent' THEN N'報價已送出' " +
                    "    WHEN so.stage_code = 'assignedCustomer' THEN N'已分配客戶' " +
                    "    WHEN EXISTS (SELECT 1 FROM customer_assignments ca WHERE ca.customer_id = c.customer_id AND ca.is_current = 1) " +
                    "      OR c.assigned_salesperson_id IS NOT NULL THEN N'已分配客戶' " +
                    "    ELSE N'待分配業務' " +
                    "  END = ? ) ");
            params.add(status.trim());
        }

        // /261
        sql.append("ORDER BY c.customer_id ASC");

        List<Map<String, Object>> list = jdbcTemplate.queryForList(sql.toString(), params.toArray());

        org.apache.poi.ss.usermodel.Workbook workbook = new org.apache.poi.xssf.usermodel.XSSFWorkbook();
        org.apache.poi.ss.usermodel.Sheet sheet = workbook.createSheet("客戶資料列表");

        // === 對齊新增表單欄位 + 最後新增「客戶狀態」欄 ===
        String[] headers = {
                "客戶編號", "建立日期", "客戶姓名", "電子信箱", "聯絡電話", "身分證字號",
                "偏好車型", "預算區間", "出廠年份區間", "顏色偏好",
                "偏好付款方式", "貸款協助需求", "是否需要舊換新", "客源管道", "備註",
                "銷售狀態"
        };

        org.apache.poi.ss.usermodel.Row headerRow = sheet.createRow(0);
        for (int i = 0; i < headers.length; i++) {
            headerRow.createCell(i).setCellValue(headers[i]);
        }

        // 客源管道 id -> 中文名稱 對照表(跟前端 sourceMap 一致)
        Map<Integer, String> sourceMap = new java.util.HashMap<>();
        sourceMap.put(1, "官方網站");
        sourceMap.put(2, "Google 搜尋");
        sourceMap.put(3, "Facebook");
        sourceMap.put(4, "Instagram");
        sourceMap.put(5, "LINE 官方帳號");
        sourceMap.put(6, "門市來客");
        sourceMap.put(7, "客戶轉介");
        sourceMap.put(8, "活動名單");
        sourceMap.put(9, "其他");
        sourceMap.put(10, "8891 汽車平台");
        sourceMap.put(11, "SUM 汽車平台");
        sourceMap.put(12, "HOT 大聯盟");
        sourceMap.put(13, "電話來詢");
        // 262
        // // 客戶狀態 id -> 中文名稱 對照表(跟前端 renderPagedTable 一致)
        // Map<Integer, String> statusMap = new java.util.HashMap<>();
        // statusMap.put(1, "待分配業務");
        // statusMap.put(2, "需求已確認");
        // statusMap.put(3, "已到店體驗");
        // statusMap.put(4, "報價已送出");
        // statusMap.put(5, "合約已簽署");
        // statusMap.put(6, "交易已完成");
        // /262
        int rowNum = 1;
        for (Map<String, Object> rowData : list) {
            org.apache.poi.ss.usermodel.Row row = sheet.createRow(rowNum++);
            int col = 0;

            row.createCell(col++).setCellValue(str(rowData.get("customer_id")));
            row.createCell(col++).setCellValue(str(rowData.get("customer_created_at")));
            row.createCell(col++).setCellValue(str(rowData.get("customer_name")));
            row.createCell(col++).setCellValue(str(rowData.get("customer_email")));
            row.createCell(col++).setCellValue(str(rowData.get("customer_phone")));
            row.createCell(col++).setCellValue(maskNationalId(str(rowData.get("customer_national_id"))));
            row.createCell(col++).setCellValue(str(rowData.get("customer_preferred_model")));

            // 預算區間合併
            row.createCell(col++).setCellValue(
                    mergeRange(rowData.get("customer_budget_min"), rowData.get("customer_budget_max")));

            // 出廠年份區間合併
            row.createCell(col++).setCellValue(
                    mergeRange(rowData.get("customer_preferred_year_from"), rowData.get("customer_preferred_year_to")));

            row.createCell(col++).setCellValue(str(rowData.get("customer_preferred_color")));
            row.createCell(col++).setCellValue(str(rowData.get("customer_payment_method")));

            Object loan = rowData.get("customer_loan_assistance_required");
            row.createCell(col++).setCellValue(toYesNo(loan, "需要", "不需要"));

            Object trade = rowData.get("customer_trade_in_required");
            row.createCell(col++).setCellValue(toYesNo(trade, "是", "否"));

            // 客源管道轉中文
            Object sourceIdObj = rowData.get("source_id");
            row.createCell(col++).setCellValue(mapIdToText(sourceIdObj, sourceMap, ""));

            row.createCell(col++).setCellValue(str(rowData.get("customer_note")));

            // 客戶狀態轉中文(放在最後一欄)
            // 263
            // Object statusIdObj = rowData.get("customer_status_id");
            // row.createCell(col++).setCellValue(mapIdToText(statusIdObj, statusMap,
            // "未設定"));
            row.createCell(col++).setCellValue(str(rowData.get("display_status")));
            // /263
        }

        for (int i = 0; i < headers.length; i++) {
            sheet.autoSizeColumn(i);
            int currentWidth = sheet.getColumnWidth(i);
            sheet.setColumnWidth(i, currentWidth + 2500);
        }

        workbook.write(response.getOutputStream());
        workbook.close();
    }

    /**
     * 完整身分證字號只提供給實際編輯流程；清單與查看 API 一律維持遮蔽。
     */
    @GetMapping("/{id}/edit-national-id")
    @PreAuthorize("hasAnyRole('ADMIN', 'SALES')")
    public Map<String, String> getNationalIdForEdit(@PathVariable String id) {
        String nationalId = customerService.getFullNationalIdForEdit(id);
        return Map.of("nationalId", nationalId == null ? "" : nationalId);
    }

    private String maskNationalId(String nationalId) {
        if (nationalId == null || nationalId.isBlank()) {
            return "";
        }
        String value = nationalId.trim().toUpperCase();
        if (value.length() <= 5) {
            return "*".repeat(value.length());
        }
        return value.substring(0, 1)
                + "*".repeat(value.length() - 5)
                + value.substring(value.length() - 4);
    }

    // === 輔助方法：安全轉字串，null 轉空字串 ===
    private String str(Object value) {
        return value != null ? value.toString() : "";
    }

    // === 輔助方法：bit/boolean 值轉中文顯示 ===
    private String toYesNo(Object value, String yesText, String noText) {
        if (value == null)
            return "";
        String v = value.toString();
        if ("true".equalsIgnoreCase(v) || "1".equals(v))
            return yesText;
        if ("false".equalsIgnoreCase(v) || "0".equals(v))
            return noText;
        return "";
    }

    // === 輔助方法：合併「起-迄」區間，缺值用 ? 補位 ===
    private String mergeRange(Object fromValue, Object toValue) {
        String from = (fromValue != null && !fromValue.toString().trim().isEmpty())
                ? fromValue.toString().trim()
                : "?";
        String to = (toValue != null && !toValue.toString().trim().isEmpty())
                ? toValue.toString().trim()
                : "?";
        return from + "-" + to;
    }

    // === 輔助方法：數字 id 轉對照表裡的中文文字，找不到時用 defaultText ===
    private String mapIdToText(Object idValue, Map<Integer, String> map, String defaultText) {
        if (idValue == null)
            return defaultText;
        try {
            int id = Integer.parseInt(idValue.toString().trim());
            return map.getOrDefault(id, defaultText);
        } catch (Exception e) {
            return defaultText;
        }
    }
}
// /251
