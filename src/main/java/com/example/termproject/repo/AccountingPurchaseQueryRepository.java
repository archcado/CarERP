package com.example.termproject.repo;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import com.example.termproject.dto.AccountingPurchaseEntryResponse;
import com.example.termproject.dto.AccountingPurchaseResponse;

@Repository
public class AccountingPurchaseQueryRepository {

    private static final String SUMMARY_SQL = """
            SELECT
                summary.accounting_purchase_id,
                summary.source_type,
                summary.accounting_status,
                summary.transaction_date,
                summary.procurement_id,
                summary.maintenance_id,
                summary.vehicle_id,
                summary.plate,
                summary.brand,
                summary.model,
                summary.[year],
                summary.color,
                summary.handled_by_employee_id,
                summary.handled_by_employee_name,
                summary.reviewed_by_employee_id,
                summary.reviewed_by_employee_name,
                summary.billing_date,
                summary.due_date,
                summary.payable_amount,
                summary.total_payments,
                summary.total_payment_reversals,
                summary.net_cash_paid,
                summary.payment_status,
                ap.note,
                ap.created_at,
                ap.updated_at
            FROM dbo.vw_purchase_accounting_summary_v3 summary
            INNER JOIN dbo.accounting_purchases ap
                    ON ap.accounting_purchase_id = summary.accounting_purchase_id
            """;

    private static final String FIND_ALL_SQL = SUMMARY_SQL + """
            ORDER BY summary.transaction_date DESC, summary.accounting_purchase_id DESC
            """;

    private static final String FIND_BY_ID_SQL = SUMMARY_SQL + """
            WHERE summary.accounting_purchase_id = ?
            """;

    private static final String EXISTS_SQL = """
            SELECT COUNT(1)
            FROM dbo.accounting_purchases
            WHERE accounting_purchase_id = ?
            """;

    private static final String FIND_ENTRIES_SQL = """
            SELECT
                ap.accounting_purchase_id,
                ape.purchase_entry_id,
                ape.entry_type_code,
                aet.entry_type_name,
                ape.entry_date,
                ape.amount,
                ape.payment_method_code,
                ape.reference_no,
                ape.is_voided,
                ape.voided_by_user_id,
                ape.voided_at,
                ape.void_reason,
                ape.note,
                ape.created_by_user_id,
                ape.created_at
            FROM dbo.accounting_purchase_entries ape
            INNER JOIN dbo.accounting_purchases ap
                    ON ap.accounting_purchase_pk = ape.accounting_purchase_pk
            INNER JOIN dbo.accounting_entry_types aet
                    ON aet.entry_type_code = ape.entry_type_code
                   AND aet.applies_to = ape.entry_scope
            WHERE ap.accounting_purchase_id = ?
            ORDER BY ape.entry_date ASC, ape.purchase_entry_id ASC
            """;

    private final JdbcTemplate jdbcTemplate;

    public AccountingPurchaseQueryRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<AccountingPurchaseResponse> findAll() {
        return jdbcTemplate.query(FIND_ALL_SQL, PURCHASE_SUMMARY_ROW_MAPPER);
    }

    public Optional<AccountingPurchaseResponse> findByAccountingPurchaseId(String accountingPurchaseId) {
        List<AccountingPurchaseResponse> rows = jdbcTemplate.query(
                FIND_BY_ID_SQL,
                PURCHASE_SUMMARY_ROW_MAPPER,
                accountingPurchaseId);

        return rows.stream().findFirst();
    }

    public boolean existsByAccountingPurchaseId(String accountingPurchaseId) {
        Integer count = jdbcTemplate.queryForObject(
                EXISTS_SQL,
                Integer.class,
                accountingPurchaseId);
        return count != null && count > 0;
    }

    public List<AccountingPurchaseEntryResponse> findEntriesByAccountingPurchaseId(String accountingPurchaseId) {
        return jdbcTemplate.query(
                FIND_ENTRIES_SQL,
                PURCHASE_ENTRY_ROW_MAPPER,
                accountingPurchaseId);
    }

    private static final RowMapper<AccountingPurchaseResponse> PURCHASE_SUMMARY_ROW_MAPPER =
            new RowMapper<>() {
                @Override
                public AccountingPurchaseResponse mapRow(ResultSet rs, int rowNum) throws SQLException {
                    return new AccountingPurchaseResponse(
                            rs.getString("accounting_purchase_id"),
                            rs.getString("source_type"),
                            rs.getString("accounting_status"),
                            toLocalDate(rs.getDate("transaction_date")),
                            rs.getString("procurement_id"),
                            rs.getString("maintenance_id"),
                            rs.getString("vehicle_id"),
                            rs.getString("plate"),
                            rs.getString("brand"),
                            rs.getString("model"),
                            getShort(rs, "year"),
                            rs.getString("color"),
                            rs.getString("handled_by_employee_id"),
                            rs.getString("handled_by_employee_name"),
                            rs.getString("reviewed_by_employee_id"),
                            rs.getString("reviewed_by_employee_name"),
                            toLocalDate(rs.getDate("billing_date")),
                            toLocalDate(rs.getDate("due_date")),
                            rs.getBigDecimal("payable_amount"),
                            rs.getBigDecimal("total_payments"),
                            rs.getBigDecimal("total_payment_reversals"),
                            rs.getBigDecimal("net_cash_paid"),
                            rs.getString("payment_status"),
                            rs.getString("note"),
                            toLocalDateTime(rs.getTimestamp("created_at")),
                            toLocalDateTime(rs.getTimestamp("updated_at")));
                }
            };

    private static final RowMapper<AccountingPurchaseEntryResponse> PURCHASE_ENTRY_ROW_MAPPER =
            new RowMapper<>() {
                @Override
                public AccountingPurchaseEntryResponse mapRow(ResultSet rs, int rowNum) throws SQLException {
                    return new AccountingPurchaseEntryResponse(
                            rs.getString("accounting_purchase_id"),
                            rs.getLong("purchase_entry_id"),
                            rs.getString("entry_type_code"),
                            rs.getString("entry_type_name"),
                            toLocalDate(rs.getDate("entry_date")),
                            rs.getBigDecimal("amount"),
                            rs.getString("payment_method_code"),
                            rs.getString("reference_no"),
                            rs.getBoolean("is_voided"),
                            getLong(rs, "voided_by_user_id"),
                            toLocalDateTime(rs.getTimestamp("voided_at")),
                            rs.getString("void_reason"),
                            rs.getString("note"),
                            getLong(rs, "created_by_user_id"),
                            toLocalDateTime(rs.getTimestamp("created_at")));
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

    private static LocalDate toLocalDate(Date date) {
        return date == null ? null : date.toLocalDate();
    }

    private static LocalDateTime toLocalDateTime(Timestamp timestamp) {
        return timestamp == null ? null : timestamp.toLocalDateTime();
    }
}

