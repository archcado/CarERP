package com.example.termproject.repo;

import java.util.ArrayList;
import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.Customer;

/**
 * 只負責跟資料庫溝通（SQL），不含任何商業邏輯判斷。
 */
@Repository
public class CustomerRepository {

    @Autowired
    private JdbcTemplate jdbcTemplate;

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

    // 238
    private Integer toInteger(Object value) {
        if (value == null)
            return null;
        if (value instanceof Number)
            return ((Number) value).intValue();
        if (value instanceof Boolean)
            return ((Boolean) value) ? 1 : 0;
        return Integer.parseInt(value.toString());
    }

    // /238
    // 把 ResultSet 一列資料轉成 Customer 物件
    private final RowMapper<Customer> customerRowMapper = (rs, rowNum) -> {
        Customer c = new Customer();
        c.setCustomer_id(rs.getString("customer_id"));
        // c.setCustomer_status_id((Integer) rs.getObject("customer_status_id"));//239
        c.setCustomer_status_id(toInteger(rs.getObject("customer_status_id")));
        c.setCustomer_name(rs.getString("customer_name"));
        c.setCustomer_email(rs.getString("customer_email"));
        c.setCustomer_phone(rs.getString("customer_phone"));
        // 一般客戶 API 僅回傳首碼與末四碼，完整值不得送到瀏覽器。
        c.setCustomer_national_id(maskNationalId(rs.getString("customer_national_id")));
        c.setCustomer_type(rs.getString("customer_type"));
        c.setCustomer_preferred_model(rs.getString("customer_preferred_model"));
        c.setCustomer_budget_min(rs.getBigDecimal("customer_budget_min"));
        c.setCustomer_budget_max(rs.getBigDecimal("customer_budget_max"));
        // c.setCustomer_preferred_year_from((Integer)
        // rs.getObject("customer_preferred_year_from"));//240
        c.setCustomer_preferred_year_from(toInteger(rs.getObject("customer_preferred_year_from")));
        // c.setCustomer_preferred_year_to((Integer)
        // rs.getObject("customer_preferred_year_to"));//241
        c.setCustomer_preferred_year_to(toInteger(rs.getObject("customer_preferred_year_to")));
        c.setCustomer_preferred_color(rs.getString("customer_preferred_color"));
        c.setCustomer_payment_method(rs.getString("customer_payment_method"));
        c.setCustomer_loan_assistance_required(rs.getBoolean("customer_loan_assistance_required"));
        c.setCustomer_trade_in_required(rs.getBoolean("customer_trade_in_required"));
        // c.setSource_id((Integer) rs.getObject("source_id"));//242
        c.setSource_id(toInteger(rs.getObject("source_id")));
        c.setCustomer_note(rs.getString("customer_note"));
        c.setCustomer_created_at(rs.getTimestamp("customer_created_at"));
        // c.setCustomer_is_deleted((Integer) rs.getObject("customer_is_deleted"));//243
        c.setCustomer_is_deleted(toInteger(rs.getObject("customer_is_deleted")));
        // 258
        c.setDisplay_status(rs.getString("display_status"));
        // /258
        return c;
    };

    public boolean existsById(String customerId) {
        String sql = "SELECT COUNT(*) FROM customers WHERE UPPER(RTRIM(LTRIM(customer_id))) = UPPER(?)";
        Integer count = jdbcTemplate.queryForObject(sql, Integer.class, customerId);
        return count != null && count > 0;
    }

    /**
     * 僅供已授權的客戶編輯流程取得完整身分證字號。
     * 一般清單與查看流程仍使用 customerRowMapper 的遮蔽值。
     */
    public String findFullNationalIdByCustomerId(String customerId) {
        String sql = """
                SELECT customer_national_id
                FROM customers
                WHERE customer_id = ?
                  AND customer_is_deleted = 0
                """;
        List<String> results = jdbcTemplate.query(
                sql,
                (rs, rowNum) -> rs.getString("customer_national_id"),
                customerId);
        return results.isEmpty() ? null : results.get(0);
    }
    // 246

    public String findMaxCustomerId() {
        String sql = "SELECT MAX(customer_id) FROM customers WHERE customer_id LIKE 'CUS%'";
        return jdbcTemplate.queryForObject(sql, String.class);
    }

    // /246
    // 249
    // public int insertCustomer(Customer c) {
    // String sql = "INSERT INTO customers (customer_id, assigned_salesperson_id,
    // customer_status_id, customer_name, customer_email, "
    // +
    // "customer_phone, customer_national_id, customer_type,
    // customer_preferred_model, " +
    // "customer_budget_min, customer_budget_max, customer_preferred_year_from,
    // customer_preferred_year_to, " +
    // "customer_preferred_color, customer_payment_method,
    // customer_loan_assistance_required, " +
    // "customer_trade_in_required, source_id, customer_note, customer_created_at,
    // customer_is_deleted) " +
    // "VALUES (?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
    // GETDATE(), 0)";
    // return jdbcTemplate.update(sql,
    // c.getCustomer_id(),
    // c.getCustomer_status_id(),
    // c.getCustomer_name(),
    // c.getCustomer_email(),
    // c.getCustomer_phone(),
    // c.getCustomer_national_id(),
    // c.getCustomer_type(),
    // c.getCustomer_preferred_model(),
    // c.getCustomer_budget_min(),
    // c.getCustomer_budget_max(),
    // c.getCustomer_preferred_year_from(),
    // c.getCustomer_preferred_year_to(),
    // c.getCustomer_preferred_color(),
    // c.getCustomer_payment_method(),
    // c.getCustomer_loan_assistance_required(),
    // c.getCustomer_trade_in_required(),
    // c.getSource_id(),
    // c.getCustomer_note());
    // }

    public String insertCustomer(Customer c) {
        String sql = "INSERT INTO customers (assigned_salesperson_id, customer_status_id, customer_name, customer_email, "
                +
                "customer_phone, customer_national_id, customer_type, customer_preferred_model, " +
                "customer_budget_min, customer_budget_max, customer_preferred_year_from, customer_preferred_year_to, " +
                "customer_preferred_color, customer_payment_method, customer_loan_assistance_required, " +
                "customer_trade_in_required, source_id, customer_note, customer_created_at, customer_is_deleted) " +
                "VALUES (NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, GETDATE(), 0); " +
                "SELECT customer_id FROM customers WHERE customer_seq = SCOPE_IDENTITY()";

        return jdbcTemplate.queryForObject(sql, String.class,
                c.getCustomer_status_id(),
                c.getCustomer_name(),
                c.getCustomer_email(),
                c.getCustomer_phone(),
                c.getCustomer_national_id(),
                c.getCustomer_type(),
                c.getCustomer_preferred_model(),
                c.getCustomer_budget_min(),
                c.getCustomer_budget_max(),
                c.getCustomer_preferred_year_from(),
                c.getCustomer_preferred_year_to(),
                c.getCustomer_preferred_color(),
                c.getCustomer_payment_method(),
                c.getCustomer_loan_assistance_required(),
                c.getCustomer_trade_in_required(),
                c.getSource_id(),
                c.getCustomer_note());
    }

    // /249
    public int updateCustomer(Customer c) {
        String sql = "UPDATE customers SET " +
                "customer_name = ?, customer_email = ?, customer_phone = ?, " +
                "customer_national_id = COALESCE(?, customer_national_id), customer_type = ?, customer_preferred_model = ?, " +
                "customer_budget_min = ?, customer_budget_max = ?, " +
                "customer_preferred_year_from = ?, customer_preferred_year_to = ?, " +
                "customer_preferred_color = ?, customer_payment_method = ?, " +
                "customer_loan_assistance_required = ?, customer_trade_in_required = ?, " +
                "source_id = ?, customer_note = ?, updated_at = GETDATE() " +
                "WHERE customer_id = ?";
        return jdbcTemplate.update(sql,
                c.getCustomer_name(),
                c.getCustomer_email(),
                c.getCustomer_phone(),
                c.getCustomer_national_id(),
                c.getCustomer_type(),
                c.getCustomer_preferred_model(),
                c.getCustomer_budget_min(),
                c.getCustomer_budget_max(),
                c.getCustomer_preferred_year_from(),
                c.getCustomer_preferred_year_to(),
                c.getCustomer_preferred_color(),
                c.getCustomer_payment_method(),
                c.getCustomer_loan_assistance_required(),
                c.getCustomer_trade_in_required(),
                c.getSource_id(),
                c.getCustomer_note(),
                c.getCustomer_id());
    }

    public int softDeleteById(String id) {
        String sql = "UPDATE customers SET customer_is_deleted = 1 WHERE customer_id = ?";
        return jdbcTemplate.update(sql, id);
    }
    // 242
    // public List<Customer> findList(String keyword, String statusId, String
    // startDate, String endDate) {
    // StringBuilder sql = new StringBuilder("SELECT * FROM customers WHERE
    // customer_is_deleted = 0 ");
    // List<Object> params = new ArrayList<>();

    // if (keyword != null && !keyword.isEmpty()) {
    // sql.append("AND (customer_name LIKE ? OR customer_phone LIKE ?) ");
    // params.add("%" + keyword + "%");
    // params.add("%" + keyword + "%");
    // }

    // // 241
    // // if (statusId != null && !statusId.isEmpty()) {
    // // try {
    // // sql.append("AND customer_status_id = ? ");
    // // params.add(Integer.parseInt(statusId));
    // // } catch (NumberFormatException e) {
    // // System.out.println("【警告】收到非數字的狀態參數: " + statusId);
    // // }
    // // }
    // if (statusId != null && !statusId.isEmpty()) {
    // try {
    // int statusIdInt = Integer.parseInt(statusId);
    // sql.append("AND customer_status_id = ? ");
    // params.add(statusIdInt);
    // } catch (NumberFormatException e) {
    // System.out.println("【警告】收到非數字的狀態參數: " + statusId);
    // }
    // }
    // // /241
    // if (startDate != null && !startDate.isEmpty() && endDate != null &&
    // !endDate.isEmpty()) {
    // sql.append("AND customer_created_at BETWEEN ? AND ? ");
    // params.add(startDate + " 00:00:00");
    // params.add(endDate + " 23:59:59");
    // }
    // sql.append("ORDER BY customer_id ASC");

    // return jdbcTemplate.query(sql.toString(), customerRowMapper,
    // params.toArray());
    // }
    // }
    // 256
    // public List<Customer> findList(String keyword, String status, String startDate, String endDate) {
    //     StringBuilder sql = new StringBuilder(
    //             "SELECT c.* FROM customers c " +
    //                     "LEFT JOIN ( " +
    //                     "   SELECT customer_id, order_status, " +
    //                     "   ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY created_at DESC) AS rn " +
    //                     "   FROM orders WHERE order_status <> 'CANCELLED' " +
    //                     ") o ON o.customer_id = c.customer_id AND o.rn = 1 " +
    //                     "LEFT JOIN ( " +
    //                     "   SELECT customer_id, stage_code, " +
    //                     "   ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY created_at DESC) AS rn " +
    //                     "   FROM sales_opportunities " +
    //                     ") so ON so.customer_id = c.customer_id AND so.rn = 1 " +
    //                     "WHERE c.customer_is_deleted = 0 " +
    //                     "  AND ( o.order_status IS NOT NULL " +
    //                     "     OR so.stage_code IN ('assignedCustomer','requirementConfirmed','storeExperienceCompleted','quotationSent') "
    //                     +
    //                     "  ) ");
    //     List<Object> params = new ArrayList<>();

    //     if (keyword != null && !keyword.isEmpty()) {
    //         sql.append("AND (c.customer_name LIKE ? OR c.customer_phone LIKE ?) ");
    //         params.add("%" + keyword + "%");
    //         params.add("%" + keyword + "%");
    //     }

    //     if (status != null && !status.isEmpty() && !"客戶狀態".equals(status)) {
    //         Integer statusIdFilter = null;
    //         if ("待分配業務".equals(status))
    //             statusIdFilter = 1;
    //         else if ("需求已確認".equals(status))
    //             statusIdFilter = 2;
    //         else if ("已到店體驗".equals(status))
    //             statusIdFilter = 3;
    //         else if ("報價已送出".equals(status))
    //             statusIdFilter = 4;
    //         else if ("合約已簽署".equals(status))
    //             statusIdFilter = 5;
    //         else if ("交易已完成".equals(status))
    //             statusIdFilter = 6;
    //         if (statusIdFilter != null) {
    //             sql.append("AND c.customer_status_id = ? ");
    //             params.add(statusIdFilter);
    //         }
    //     }

    //     if (startDate != null && !startDate.isEmpty() && endDate != null && !endDate.isEmpty()) {
    //         sql.append("AND c.customer_created_at BETWEEN ? AND ? ");
    //         params.add(startDate + " 00:00:00");
    //         params.add(endDate + " 23:59:59");
    //     }

    //     sql.append("ORDER BY c.customer_id ASC");

    //     return jdbcTemplate.query(sql.toString(), customerRowMapper, params.toArray());
    // }

public List<Customer> findList(String keyword, String status, String startDate, String endDate) {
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
        "   SELECT customer_id, stage_code, " +
        "   ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY created_at DESC) AS rn " +
        "   FROM sales_opportunities " +
        ") so ON so.customer_id = c.customer_id AND so.rn = 1 " +
        "WHERE c.customer_is_deleted = 0 "
    );
    List<Object> params = new ArrayList<>();

    if (keyword != null && !keyword.isEmpty()) {
        sql.append("AND (c.customer_name LIKE ? OR c.customer_phone LIKE ?) ");
        params.add("%" + keyword + "%");
        params.add("%" + keyword + "%");
    }

    if (status != null && !status.isEmpty() && !"客戶狀態".equals(status) && !"銷售狀態".equals(status)) {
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
        params.add(status);
    }

    if (startDate != null && !startDate.isEmpty() && endDate != null && !endDate.isEmpty()) {
        sql.append("AND c.customer_created_at BETWEEN ? AND ? ");
        params.add(startDate + " 00:00:00");
        params.add(endDate + " 23:59:59");
    }

    sql.append("ORDER BY c.customer_id ASC");

    return jdbcTemplate.query(sql.toString(), customerRowMapper, params.toArray());
}



// /256
    // /242
}
