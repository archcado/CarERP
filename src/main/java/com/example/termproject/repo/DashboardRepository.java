package com.example.termproject.repo;

import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class DashboardRepository {

    private static final String SUMMARY_SQL = """
            SELECT
                (SELECT COUNT_BIG(1)
                   FROM dbo.customers c
                  WHERE c.assigned_salesperson_id IS NULL
                    AND c.customer_is_deleted = 0) AS unassigned_customers,
                (SELECT COUNT_BIG(1)
                   FROM dbo.sales_opportunities o
                  WHERE o.status_code = 'open') AS open_opportunities,
                (SELECT COUNT_BIG(1)
                   FROM dbo.orders o
                  WHERE o.order_status = 'COMPLETED'
                    AND o.created_at >= ?
                    AND o.created_at < ?) AS completed_orders,
                (SELECT COALESCE(SUM(CAST(p.purchase_price AS BIGINT)), 0)
                   FROM dbo.procurements p
                  WHERE p.procurement_status = 'COMPLETED'
                    AND p.completed_at >= ?
                    AND p.completed_at < ?) AS monthly_procurement_amount,
                (SELECT COALESCE(SUM(CAST(v.recognized_revenue AS BIGINT)), 0)
                   FROM dbo.vw_sales_accounting_summary_v3 v
                  WHERE v.transaction_date >= ?
                    AND v.transaction_date < ?) AS monthly_recognized_revenue,
                (SELECT COALESCE(SUM(CAST(v.gross_profit AS BIGINT)), 0)
                   FROM dbo.vw_sales_accounting_summary_v3 v
                  WHERE v.transaction_date >= ?
                    AND v.transaction_date < ?) AS monthly_gross_profit,
                (SELECT COALESCE(SUM(CAST(e.amount * t.cash_effect AS BIGINT)), 0)
                   FROM dbo.accounting_sales_entries e
                   JOIN dbo.accounting_entry_types t
                     ON t.entry_type_code = e.entry_type_code
                    AND t.applies_to = e.entry_scope
                  WHERE e.is_voided = 0
                    AND t.cash_effect > 0
                    AND e.entry_date >= ?
                    AND e.entry_date < ?) AS monthly_receipts,
                (SELECT COALESCE(SUM(CAST(e.amount * (-t.cash_effect) AS BIGINT)), 0)
                   FROM dbo.accounting_purchase_entries e
                   JOIN dbo.accounting_entry_types t
                     ON t.entry_type_code = e.entry_type_code
                    AND t.applies_to = e.entry_scope
                  WHERE e.is_voided = 0
                    AND t.cash_effect < 0
                    AND e.entry_date >= ?
                    AND e.entry_date < ?) AS monthly_expenses,
                (SELECT COALESCE(SUM(CAST(
                             CASE WHEN v.recognized_revenue > v.net_cash_received
                                  THEN v.recognized_revenue - v.net_cash_received
                                  ELSE 0 END AS BIGINT)), 0)
                   FROM dbo.vw_sales_accounting_summary_v3 v) AS outstanding_receivables,
                (SELECT COUNT_BIG(1)
                   FROM dbo.orders o
                  WHERE o.order_status <> 'CANCELLED'
                    AND o.created_at >= ?
                    AND o.created_at < ?) AS monthly_created_orders,
                (SELECT COUNT_BIG(1)
                   FROM dbo.orders o
                  WHERE o.order_status = 'PENDING') AS pending_orders,
                (SELECT COUNT_BIG(1)
                   FROM dbo.orders o
                  WHERE o.order_status = 'COMPLETED'
                    AND o.created_at >= ?
                    AND o.created_at < ?) AS monthly_completed_orders,
                (SELECT COUNT_BIG(1)
                   FROM dbo.orders o
                  WHERE o.order_status = 'CANCELLED'
                    AND o.created_at >= ?
                    AND o.created_at < ?) AS monthly_cancelled_orders,
                (SELECT COUNT_BIG(1)
                   FROM dbo.vehicles v
                  WHERE v.current_status = 'STOCK') AS stock_vehicles,
                (SELECT COUNT_BIG(1)
                   FROM dbo.vehicles v
                  WHERE v.current_status = 'SOLD') AS sold_vehicles,
                (SELECT COUNT_BIG(1)
                   FROM dbo.vehicles v
                  WHERE v.current_status = 'PREPARING') AS preparing_vehicles,
                (SELECT MAX(CAST(v.updated_at AS DATETIME2(0)))
                   FROM dbo.vehicles v) AS vehicle_last_updated_at
            """;

    private final JdbcTemplate jdbcTemplate;

    public DashboardRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public DashboardSummaryRow findSummary(LocalDate start, LocalDate endExclusive) {
        return jdbcTemplate.queryForObject(
                SUMMARY_SQL,
                (rs, rowNum) -> new DashboardSummaryRow(
                        rs.getLong("unassigned_customers"),
                        rs.getLong("completed_orders"),
                        rs.getLong("open_opportunities"),
                        rs.getLong("monthly_procurement_amount"),
                        rs.getLong("monthly_recognized_revenue"),
                        rs.getLong("monthly_gross_profit"),
                        rs.getLong("monthly_receipts"),
                        rs.getLong("monthly_expenses"),
                        rs.getLong("outstanding_receivables"),
                        rs.getLong("monthly_created_orders"),
                        rs.getLong("pending_orders"),
                        rs.getLong("monthly_completed_orders"),
                        rs.getLong("monthly_cancelled_orders"),
                        rs.getLong("stock_vehicles"),
                        rs.getLong("sold_vehicles"),
                        rs.getLong("preparing_vehicles"),
                        toLocalDateTime(rs.getTimestamp("vehicle_last_updated_at"))),
                start,
                endExclusive,
                start,
                endExclusive,
                start,
                endExclusive,
                start,
                endExclusive,
                start,
                endExclusive,
                start,
                endExclusive,
                start,
                endExclusive,
                start,
                endExclusive,
                start,
                endExclusive);
    }

    private static LocalDateTime toLocalDateTime(Timestamp value) {
        return value == null ? null : value.toLocalDateTime();
    }

    public record DashboardSummaryRow(
            long unassignedCustomers,
            long completedOrders,
            long openOpportunities,
            long monthlyProcurementAmount,
            long monthlyRecognizedRevenue,
            long monthlyGrossProfit,
            long monthlyReceipts,
            long monthlyExpenses,
            long outstandingReceivables,
            long monthlyCreatedOrders,
            long pendingOrders,
            long monthlyCompletedOrders,
            long monthlyCancelledOrders,
            long stockVehicles,
            long soldVehicles,
            long preparingVehicles,
            LocalDateTime vehicleLastUpdatedAt
    ) {}
}
