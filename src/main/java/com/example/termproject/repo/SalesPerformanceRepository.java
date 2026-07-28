package com.example.termproject.repo;

import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.List;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class SalesPerformanceRepository {

    private static final String FIND_SALESPERSON_PERFORMANCE_SQL = """
            WITH active_salespersons AS (
                SELECT
                    s.salesperson_id,
                    s.employee_id,
                    e.employee_name,
                    s.accepting_assignments
                FROM dbo.salespersons s
                INNER JOIN dbo.employees e
                    ON e.employee_id = s.employee_id
                WHERE e.employment_status = 'ACTIVE'
            ),
            current_assignment_summary AS (
                SELECT
                    a.salesperson_id,
                    COUNT(1) AS current_customer_count
                FROM dbo.customer_assignments a
                WHERE a.is_current = 1
                GROUP BY a.salesperson_id
            ),
            period_assignment_summary AS (
                SELECT
                    a.salesperson_id,
                    COUNT(DISTINCT a.customer_id) AS period_assigned_customer_count
                FROM dbo.customer_assignments a
                WHERE a.assigned_at < ?
                  AND (a.unassigned_at IS NULL OR a.unassigned_at > ?)
                GROUP BY a.salesperson_id
            ),
            opportunity_summary AS (
                SELECT
                    o.salesperson_id,
                    COUNT(1) AS monthly_won_opportunity_count,
                    COALESCE(CAST(SUM(COALESCE(linked_order.total_amount, o.quoted_amount, 0)) AS BIGINT), 0)
                        AS monthly_won_opportunity_amount
                FROM dbo.sales_opportunities o
                LEFT JOIN dbo.sales_opportunity_order_links opportunity_order
                    ON opportunity_order.opportunity_id = o.opportunity_id
                LEFT JOIN dbo.orders linked_order
                    ON linked_order.order_id = opportunity_order.order_id
                WHERE o.status_code = 'won'
                  AND o.completed_at >= ?
                  AND o.completed_at < ?
                GROUP BY o.salesperson_id
            )
            SELECT
                asp.salesperson_id,
                asp.employee_id,
                asp.employee_name,
                asp.accepting_assignments,
                COALESCE(current_asg.current_customer_count, 0) AS current_customer_count,
                COALESCE(period_asg.period_assigned_customer_count, 0) AS period_assigned_customer_count,
                COALESCE(opp.monthly_won_opportunity_count, 0) AS monthly_won_opportunity_count,
                COALESCE(opp.monthly_won_opportunity_amount, 0) AS monthly_won_opportunity_amount
            FROM active_salespersons asp
            LEFT JOIN current_assignment_summary current_asg
                ON current_asg.salesperson_id = asp.salesperson_id
            LEFT JOIN period_assignment_summary period_asg
                ON period_asg.salesperson_id = asp.salesperson_id
            LEFT JOIN opportunity_summary opp
                ON opp.salesperson_id = asp.salesperson_id
            ORDER BY asp.salesperson_id ASC
            """;

    private final JdbcTemplate jdbcTemplate;

    public SalesPerformanceRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<SalespersonPerformanceRow> findSalespersonPerformance(
            LocalDateTime startDate,
            LocalDateTime endExclusive) {

        return jdbcTemplate.query(
                FIND_SALESPERSON_PERFORMANCE_SQL,
                (resultSet, rowNum) -> new SalespersonPerformanceRow(
                        resultSet.getString("salesperson_id"),
                        resultSet.getString("employee_id"),
                        resultSet.getString("employee_name"),
                        resultSet.getBoolean("accepting_assignments"),
                        resultSet.getInt("current_customer_count"),
                        resultSet.getInt("period_assigned_customer_count"),
                        resultSet.getInt("monthly_won_opportunity_count"),
                        resultSet.getLong("monthly_won_opportunity_amount")),
                Timestamp.valueOf(endExclusive),
                Timestamp.valueOf(startDate),
                Timestamp.valueOf(startDate),
                Timestamp.valueOf(endExclusive));
    }

    public record SalespersonPerformanceRow(
            String salespersonId,
            String employeeId,
            String employeeName,
            boolean acceptingAssignments,
            int currentCustomerCount,
            int periodAssignedCustomerCount,
            int monthlyWonOpportunityCount,
            long monthlyWonOpportunityAmount) {
    }
}
