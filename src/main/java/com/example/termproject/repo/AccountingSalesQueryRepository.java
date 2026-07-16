package com.example.termproject.repo;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;
import java.util.Optional;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import com.example.termproject.dto.AccountingSalesEntryResponse;
import com.example.termproject.dto.AccountingSalesResponse;

@Repository
public class AccountingSalesQueryRepository {

    private static final String SUMMARY_SQL = """
            SELECT
                summary.accounting_sales_id,
                summary.order_id,
                summary.source_type,
                summary.accounting_status,
                summary.transaction_date,
                summary.customer_id,
                summary.customer_name,
                summary.vehicle_id,
                summary.plate,
                summary.brand,
                summary.model,
                summary.[year],
                summary.color,
                summary.salesperson_id,
                summary.salesperson_name,
                summary.handled_by_employee_id,
                summary.handled_by_employee_name,
                summary.reviewed_by_employee_id,
                summary.reviewed_by_employee_name,
                summary.order_total_amount,
                summary.order_payment_method_code,
                summary.recognized_revenue,
                summary.total_cash_receipts,
                summary.total_cash_refunds,
                summary.net_cash_received,
                summary.acquisition_cost,
                summary.preparation_cost,
                summary.commission_amount,
                summary.gross_profit,
                summary.gross_margin_rate,
                summary.contribution_profit,
                summary.payment_status,
                sales.note
            FROM dbo.vw_sales_accounting_summary_v3 summary
            INNER JOIN dbo.accounting_sales sales
                    ON sales.accounting_sales_id = summary.accounting_sales_id
            """;

    private static final String FIND_ALL_SQL = SUMMARY_SQL + """
            ORDER BY summary.transaction_date DESC, summary.accounting_sales_id DESC
            """;

    private static final String FIND_BY_ID_SQL = SUMMARY_SQL + """
            WHERE summary.accounting_sales_id = ?
            """;

    private static final String EXISTS_SQL = """
            SELECT COUNT(1)
            FROM dbo.accounting_sales
            WHERE accounting_sales_id = ?
            """;

    private static final String FIND_ENTRIES_SQL = """
            SELECT
                ledger.accounting_sales_id,
                ledger.order_id,
                ledger.sales_entry_id,
                ledger.entry_date,
                ledger.entry_type_code,
                ledger.entry_type_name,
                ledger.amount,
                ledger.payment_method_code,
                ledger.reference_no,
                ledger.is_voided,
                ledger.voided_by_user_id,
                ledger.voided_at,
                ledger.void_reason,
                ledger.created_by_user_id,
                ledger.created_at,
                ledger.cash_delta,
                ledger.revenue_delta,
                ledger.running_net_cash_received,
                ledger.running_recognized_revenue
            FROM dbo.vw_sales_accounting_ledger_v3 ledger
            WHERE ledger.accounting_sales_id = ?
            ORDER BY ledger.entry_date ASC, ledger.sales_entry_id ASC
            """;

    private final JdbcTemplate jdbcTemplate;

    public AccountingSalesQueryRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<AccountingSalesResponse> findAll() {
        return jdbcTemplate.query(FIND_ALL_SQL, SALES_SUMMARY_ROW_MAPPER);
    }

    public Optional<AccountingSalesResponse> findByAccountingSalesId(String accountingSalesId) {
        List<AccountingSalesResponse> rows = jdbcTemplate.query(
                FIND_BY_ID_SQL,
                SALES_SUMMARY_ROW_MAPPER,
                accountingSalesId);

        return rows.stream().findFirst();
    }

    public boolean existsByAccountingSalesId(String accountingSalesId) {
        Integer count = jdbcTemplate.queryForObject(
                EXISTS_SQL,
                Integer.class,
                accountingSalesId);
        return count != null && count > 0;
    }

    public List<AccountingSalesEntryResponse> findEntriesByAccountingSalesId(String accountingSalesId) {
        return jdbcTemplate.query(
                FIND_ENTRIES_SQL,
                SALES_ENTRY_ROW_MAPPER,
                accountingSalesId);
    }

    private static final RowMapper<AccountingSalesResponse> SALES_SUMMARY_ROW_MAPPER =
            new RowMapper<>() {
                @Override
                public AccountingSalesResponse mapRow(ResultSet rs, int rowNum) throws SQLException {
                    return new AccountingSalesResponse(
                            rs.getString("accounting_sales_id"),
                            rs.getString("order_id"),
                            rs.getString("source_type"),
                            rs.getString("accounting_status"),
                            toLocalDate(rs.getDate("transaction_date")),
                            rs.getString("customer_id"),
                            rs.getString("customer_name"),
                            rs.getString("vehicle_id"),
                            rs.getString("plate"),
                            rs.getString("brand"),
                            rs.getString("model"),
                            getShort(rs, "year"),
                            rs.getString("color"),
                            rs.getString("salesperson_id"),
                            rs.getString("salesperson_name"),
                            rs.getString("handled_by_employee_id"),
                            rs.getString("handled_by_employee_name"),
                            rs.getString("reviewed_by_employee_id"),
                            rs.getString("reviewed_by_employee_name"),
                            rs.getBigDecimal("order_total_amount"),
                            rs.getString("order_payment_method_code"),
                            rs.getBigDecimal("recognized_revenue"),
                            rs.getBigDecimal("total_cash_receipts"),
                            rs.getBigDecimal("total_cash_refunds"),
                            rs.getBigDecimal("net_cash_received"),
                            rs.getBigDecimal("acquisition_cost"),
                            rs.getBigDecimal("preparation_cost"),
                            rs.getBigDecimal("commission_amount"),
                            rs.getBigDecimal("gross_profit"),
                            rs.getBigDecimal("gross_margin_rate"),
                            rs.getBigDecimal("contribution_profit"),
                            rs.getString("payment_status"),
                            rs.getString("note"));
                }
            };

    private static final RowMapper<AccountingSalesEntryResponse> SALES_ENTRY_ROW_MAPPER =
            new RowMapper<>() {
                @Override
                public AccountingSalesEntryResponse mapRow(ResultSet rs, int rowNum) throws SQLException {
                    return new AccountingSalesEntryResponse(
                            rs.getString("accounting_sales_id"),
                            rs.getString("order_id"),
                            rs.getLong("sales_entry_id"),
                            toLocalDate(rs.getDate("entry_date")),
                            rs.getString("entry_type_code"),
                            rs.getString("entry_type_name"),
                            rs.getBigDecimal("amount"),
                            rs.getString("payment_method_code"),
                            rs.getString("reference_no"),
                            rs.getBoolean("is_voided"),
                            getLong(rs, "voided_by_user_id"),
                            rs.getTimestamp("voided_at") == null ? null : rs.getTimestamp("voided_at").toLocalDateTime(),
                            rs.getString("void_reason"),
                            getLong(rs, "created_by_user_id"),
                            rs.getTimestamp("created_at") == null ? null : rs.getTimestamp("created_at").toLocalDateTime(),
                            rs.getBigDecimal("cash_delta"),
                            rs.getBigDecimal("revenue_delta"),
                            rs.getBigDecimal("running_net_cash_received"),
                            rs.getBigDecimal("running_recognized_revenue"));
                }
            };

    private static Short getShort(ResultSet rs, String column) throws SQLException {
        short value = rs.getShort(column);
        return rs.wasNull() ? null : value;
    }

    private static Long getLong(ResultSet rs, String column) throws SQLException {
        long value = rs.getLong(column);
        return rs.wasNull() ? null : value;
    }

    private static java.time.LocalDate toLocalDate(Date date) {
        return date == null ? null : date.toLocalDate();
    }
}

