package com.example.termproject.service;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.example.termproject.entity.Customer;
import com.example.termproject.repo.CustomerRepository;
import com.example.termproject.repo.SalesOpportunityRepository;

/**
 * 商業邏輯層：驗證、中文轉代碼、資料組裝，全部從原本的 Controller 搬過來，
 * 邏輯順序與判斷條件完全沒有更動。
 */
@Service
public class CustomerService {

    @Autowired
    private CustomerRepository customerRepository;

    @Autowired
    private SalesOpportunityRepository salesOpportunityRepository;

    public String saveCustomer(Map<String, Object> data) {

        String customerId = "";
        if (data.get("customer_id") != null) {
            customerId = data.get("customer_id").toString().trim();
        }
        if (customerId.isEmpty()) {
            return "{\"status\": \"error\", \"message\": \"後端接收失敗：客戶編號不能為空！\"}";
        }

        // === 建立日期安全攔截防線：禁止超過當天 ===
        if (data.get("customer_created_at") != null || data.get("modaldate") != null) {
            String rawDate = data.get("customer_created_at") != null
                    ? data.get("customer_created_at").toString().trim()
                    : data.get("modaldate").toString().trim();
            if (!rawDate.isEmpty()) {
                try {
                    String formattedRawDate = rawDate.replace("/", "-");
                    java.time.LocalDate inputDate = java.time.LocalDate.parse(formattedRawDate);
                    java.time.LocalDate today = java.time.LocalDate.now();
                    if (inputDate.isAfter(today)) {
                        System.out.println("【後端攔截】偵測到不合理日期，拒絕寫入：" + rawDate);
                        return "{\"status\": \"error\", \"message\": \"後端攔截失敗：建立日期不可超過填入日期當天(未來時間)！\"}";
                    }
                } catch (Exception e) {
                    System.out.println("日期解析失敗跳過檢查：" + e.getMessage());
                }
            }
        }

        // 客戶主檔狀態不再由客戶管理頁控制；銷售狀態由分配、商機及訂單推導。
        Integer statusId = 1;

        // String sourceStr = data.get("source_id") != null ?
        // data.get("source_id").toString().trim() : "";
        // Integer sourceId = 1;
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
        // 265
        String sourceStr = data.get("source_id") != null ? data.get("source_id").toString().trim() : "";
        Integer sourceId = 1; // 官方網站（預設）
        if ("Google 搜尋".equals(sourceStr))
            sourceId = 2;
        else if ("Facebook".equals(sourceStr))
            sourceId = 3;
        else if ("Instagram".equals(sourceStr))
            sourceId = 4;
        else if ("LINE 官方帳號".equals(sourceStr))
            sourceId = 5;
        else if ("門市來客".equals(sourceStr))
            sourceId = 6;
        else if ("客戶轉介".equals(sourceStr))
            sourceId = 7;
        else if ("活動名單".equals(sourceStr))
            sourceId = 8;
        else if ("其他".equals(sourceStr))
            sourceId = 9;
        else if ("8891 汽車平台".equals(sourceStr))
            sourceId = 10;
        else if ("SUM 汽車平台".equals(sourceStr))
            sourceId = 11;
        else if ("HOT 大聯盟".equals(sourceStr))
            sourceId = 12;
        else if ("電話來詢".equals(sourceStr))
            sourceId = 13;
// /265
        Object rawLoan = data.get("customer_loan_assistance_required");
        Object rawTrade = data.get("customer_trade_in_required");
        Boolean loanBit = rawLoan != null
                && ("1".equals(rawLoan.toString()) || "true".equalsIgnoreCase(rawLoan.toString()));
        Boolean tradeBit = rawTrade != null
                && ("1".equals(rawTrade.toString()) || "true".equalsIgnoreCase(rawTrade.toString()));

        BigDecimal budgetMin = null;
        BigDecimal budgetMax = null;
        try {
            if (data.get("customer_budget_min") != null
                    && !data.get("customer_budget_min").toString().trim().isEmpty()) {
                budgetMin = new BigDecimal(data.get("customer_budget_min").toString().trim());
            }
            if (data.get("customer_budget_max") != null
                    && !data.get("customer_budget_max").toString().trim().isEmpty()) {
                budgetMax = new BigDecimal(data.get("customer_budget_max").toString().trim());
            }
        } catch (Exception e) {
            // 與原邏輯一致：轉換失敗直接忽略
        }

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
            // 與原邏輯一致：轉換失敗直接忽略
        }

        String mCarModel = data.get("customer_preferred_model") != null
                ? data.get("customer_preferred_model").toString().trim()
                : "";
        if (mCarModel.isEmpty() && budgetMin == null && budgetMax == null) {
            return "{\"status\": \"error\", \"message\": \"後端攔截：購車偏好的「偏好車型」與「預算區間」至少需填寫其中一項！\"}";
        }

        Customer customer = new Customer();
        customer.setCustomer_id(customerId);
        customer.setCustomer_status_id(statusId);
        customer.setCustomer_name((String) data.get("customer_name"));
        customer.setCustomer_email((String) data.get("customer_email"));
        customer.setCustomer_phone((String) data.get("customer_phone"));
        String nationalId = data.get("customer_national_id") == null
                ? null
                : data.get("customer_national_id").toString().trim().toUpperCase();
        boolean existingCustomer = customerRepository.existsById(customerId);
        if (existingCustomer && (nationalId == null || nationalId.isBlank() || nationalId.contains("*"))) {
            // 編輯既有客戶時，遮蔽值不得覆蓋資料庫中的完整身分證字號。
            nationalId = null;
        } else if (nationalId != null && !nationalId.isBlank()
                && !nationalId.matches("^[A-Z][12][0-9]{8}$")) {
            return "{\"status\": \"error\", \"message\": \"身分證字號格式不正確，請輸入 1 個英文字母與 9 位數字。\"}";
        }
        customer.setCustomer_national_id(nationalId);
        customer.setCustomer_type((String) data.get("customer_type"));
        customer.setCustomer_preferred_model((String) data.get("customer_preferred_model"));
        customer.setCustomer_budget_min(budgetMin);
        customer.setCustomer_budget_max(budgetMax);
        customer.setCustomer_preferred_year_from(yearFrom);
        customer.setCustomer_preferred_year_to(yearTo);
        customer.setCustomer_preferred_color((String) data.get("customer_preferred_color"));
        customer.setCustomer_payment_method((String) data.get("customer_payment_method"));
        customer.setCustomer_loan_assistance_required(loanBit);
        customer.setCustomer_trade_in_required(tradeBit);
        customer.setSource_id(sourceId);
        customer.setCustomer_note((String) data.get("customer_note"));

        try {
            if (existingCustomer) {
                System.out.println("檢查結果：編號已存在，執行新表 UPDATE 流程。");
                customerRepository.updateCustomer(customer);
                return "{\"status\": \"success\", \"message\": \"客戶新資料已成功更新！\"}";
                // 250
                // } else {
                // System.out.println("檢查結果：新編號，執行新表 INSERT 流程。");
                // customerRepository.insertCustomer(customer);
                // return "{\"status\": \"success\", \"message\": \"新客戶資料已成功寫入新資料表！\"}";
                // }

            } else {
                System.out.println("檢查結果：新編號，執行新表 INSERT 流程。");
                String newCustomerId = customerRepository.insertCustomer(customer);
                return "{\"status\": \"success\", \"message\": \"新客戶資料已成功寫入新資料表！客戶編號：" + newCustomerId + "\"}";
            }
            // /250
        } catch (Exception e) {
            e.printStackTrace();
            return "{\"status\": \"error\", \"message\": \"新資料表執行失敗: " + e.getMessage() + "\"}";
        }
    }

    public List<Customer> getCustomerList(String keyword, String status, String startDate, String endDate) {
        // 客戶管理與業務工作台、銷售漏斗共用同一份商機終態。
        // 此處只觸發業務模組既有同步；訂單是否可檢視仍由商機－訂單關聯決定。
        return customerRepository.findList(keyword, status, startDate, endDate);
    }

    public void synchronizeSalesStages() {
        salesOpportunityRepository.syncFullySignedContracts(null);
    }

    public String getFullNationalIdForEdit(String customerId) {
        return customerRepository.findFullNationalIdByCustomerId(customerId);
    }

    public String softDeleteCustomer(String id) {
        try {
            customerRepository.softDeleteById(id);
            return "{\"status\": \"success\", \"message\": \"資料已移至回收桶！\"}";
        } catch (Exception e) {
            return "{\"status\": \"error\", \"message\": \"" + e.getMessage() + "\"}";
        }
    }
    // 247

    public String generateNextCustomerId() {
        String maxId = customerRepository.findMaxCustomerId();
        int nextNumber = 1;
        if (maxId != null && !maxId.isEmpty()) {
            String numberPart = maxId.replaceAll("[^0-9]", "");
            nextNumber = Integer.parseInt(numberPart) + 1;
        }
        return String.format("CUS%03d", nextNumber);
    }

    // /247

}
