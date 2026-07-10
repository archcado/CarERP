package com.example.termproject.controller;

import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;

// @RestController
// @RequestMapping("/api/customers")
// @CrossOrigin(origins = "*")
public class CustomerController {

    @Autowired
    private JdbcTemplate jdbcTemplate;

    
    @PostMapping("/add")
    public String addCustomer(@RequestBody Map<String, Object> data) {
        // 🌟 強固修正：同時檢查大寫 "modalId" 與小寫 "modalid"，徹底防範前後端名稱不一致
        String modalId = "";
        if (data.get("modalid") != null) {
            modalId = data.get("modalid").toString().trim();
        } else if (data.get("modalId") != null) {
            modalId = data.get("modalId").toString().trim();
        }

        System.out.println("====== 後端接收檢查 ======");
        System.out.println("提取出的客戶編號 modalId: [" + modalId + "]");

        // 如果沒有編號，直接回傳錯誤，不進行資料庫操作
        if (modalId.isEmpty()) {
            return "{\"status\": \"error\", \"message\": \"後端接收失敗：客戶編號 (modalid) 不能為空！\"}";
        }

        // 1. 先去資料庫查詢這個 modalid 是否已經存在
        String checkSql = "SELECT COUNT(*) FROM customer_management WHERE modalid = ?";
        Integer count = jdbcTemplate.queryForObject(checkSql, Integer.class, modalId);
        System.out.println("資料庫中查到的重複筆數: " + count);

        try {
            if (count != null && count > 0) {
                // === 2. 存在 ➡️ 執行更新 (UPDATE) ===
                System.out.println("檢查結果：編號已存在，執行 UPDATE 流程。");
                String updateSql = "UPDATE customer_management SET " +
                        "modaldate = ?, modalstatus = ?, modalname = ?, modalemail = ?, modalphone = ?, " +
                        "modalidentificationcard = ?, modalcustomertype = ?, modalcarmodel = ?, modalbudget = ?, " +
                        "modalyear = ?, modalcolor = ?, modalpayment = ?, modalloan = ?, modaltrade = ?, " +
                        "modalsales = ?, modalsource = ?, modalnote = ? " +
                        "WHERE modalid = ?";

                jdbcTemplate.update(updateSql,
                        data.get("modaldate"),
                        data.get("modalstatus"),
                        data.get("modalname"),
                        data.get("modalemail"),
                        data.get("modalphone"),
                        data.get("modalidentificationcard"),
                        data.get("modalcustomertype"),
                        data.get("modalcarmodel"),
                        data.get("modalbudget"),
                        data.get("modalyear"),
                        data.get("modalcolor"),
                        data.get("modalpayment"),
                        data.get("modalloan"),
                        data.get("modaltrade"),
                        data.get("modalsales"),
                        data.get("modalsource"),
                        data.get("modalnote"),
                        modalId // 作為 WHERE 的條件
                );
                return "{\"status\": \"success\", \"message\": \"客戶資料已成功更新至 MAMP 資料庫！\"}";

            } else {
                // === 3. 不存在 ➡️ 執行新增 (INSERT) ===
                System.out.println("檢查結果：新編號，執行 INSERT 流程。");
                String insertSql = "INSERT INTO customer_management (modalid, modaldate, modalstatus, " +
                        "modalname, modalemail, modalphone, modalidentificationcard, modalcustomertype, modalcarmodel, "
                        +
                        "modalbudget, modalyear, modalcolor, modalpayment, modalloan, modaltrade, modalsales, " +
                        "modalsource, modalnote, is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)";

                jdbcTemplate.update(insertSql,
                        modalId,
                        data.get("modaldate"),
                        data.get("modalstatus"),
                        data.get("modalname"),
                        data.get("modalemail"),
                        data.get("modalphone"),
                        data.get("modalidentificationcard"),
                        data.get("modalcustomertype"),
                        data.get("modalcarmodel"),
                        data.get("modalbudget"),
                        data.get("modalyear"),
                        data.get("modalcolor"),
                        data.get("modalpayment"),
                        data.get("modalloan"),
                        data.get("modaltrade"),
                        data.get("modalsales"),
                        data.get("modalsource"),
                        data.get("modalnote"));
                return "{\"status\": \"success\", \"message\": \"新客戶資料已成功新增至 MAMP 資料庫！\"}";
            }
        } catch (Exception e) {
            e.printStackTrace();
            return "{\"status\": \"error\", \"message\": \"SQL執行失敗: " + e.getMessage() + "\"}";
        }
    }
   
    // 2. 動態複合條件查詢（完美符合 Excel 的 10 種複合篩選邏輯）
    @GetMapping("/list")
    public List<Map<String, Object>> getCustomerList(
            @RequestParam(value = "keyword", required = false) String keyword,
            @RequestParam(value = "status", required = false) String status,
            @RequestParam(value = "startDate", required = false) String startDate,
            @RequestParam(value = "endDate", required = false) String endDate) {

        // 基本 SQL 語句（預設排除軟刪除）
        StringBuilder sql = new StringBuilder(
                "SELECT modalid, modaldate, modalstatus, modalname, modalemail, modalphone, " +
                        "modalidentificationcard, modalcustomertype, modalcarmodel, modalbudget, " +
                        "modalyear, modalcolor, modalpayment, modalloan, modaltrade, modalsales, " +
                        "modalsource, modalnote " +
                        "FROM customer_management " +
                        "WHERE is_deleted = 0 ");

        // 用來動態存放 SQL 參數的陣列
        java.util.List<Object> params = new java.util.ArrayList<>();

        // 💡 條件一：輸入框（姓名或聯絡電話）
        if (keyword != null && !keyword.trim().isEmpty()) {
            // 使用 LIKE 進行模糊查詢，同時比對姓名或電話
            sql.append("AND (modalname LIKE ? OR modalphone LIKE ?) ");
            params.add("%" + keyword.trim() + "%");
            params.add("%" + keyword.trim() + "%");
        }

        // 💡 條件二：客戶狀態下拉選單
        if (status != null && !status.trim().isEmpty()) {
            sql.append("AND modalstatus = ? ");
            params.add(status.trim());
        }

      
       // 條件三：起始日期與結束日期 (必須同時填寫才生效)
        if (startDate != null && !startDate.trim().isEmpty() && endDate != null && !endDate.trim().isEmpty()) {
            // 💡 終極修正：直接用 SUBSTRING 強制切出 'YYYY-MM-DD' 前10個字，徹底無視任何隱藏空格或斜線
            sql.append(" AND SUBSTRING(REPLACE(modaldate, '/', '-'), 1, 10) BETWEEN ? AND ? ");
            params.add(startDate.trim().replace("/", "-")); // 前端如果是斜線，Java 幫它轉成橫線
            params.add(endDate.trim().replace("/", "-"));
        }
        

        // 最後加上您指定的排序：依照客戶編號由小到大排列
        sql.append("ORDER BY modalid ASC");

        System.out.println("====== 執行複合搜尋 SQL ======");
        System.out.println("SQL: " + sql.toString());
        System.out.println("參數: " + params);

        // 執行查詢並回傳結果
        return jdbcTemplate.queryForList(sql.toString(), params.toArray());
    }

   
    // 3. 軟刪除客戶
    @PostMapping("/delete/{id}")
    public String deleteCustomer(@PathVariable String id) {
        String sql = "UPDATE customer_management SET is_deleted = 1, deleted_at = NOW() WHERE modalid = ?";
        try {
            int rows = jdbcTemplate.update(sql, id);
            if (rows > 0) {
                return "{\"status\": \"success\", \"message\": \"資料已移至資源回收桶（軟刪除）！\"}";
            } else {
                return "{\"status\": \"error\", \"message\": \"找不到該客戶編號。\"}";
            }
        } catch (Exception e) {
            return "{\"status\": \"error\", \"message\": \"" + e.getMessage() + "\"}";
        }
    }
}
