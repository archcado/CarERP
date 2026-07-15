package com.example.termproject.repo;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.List;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import com.example.termproject.dto.SalespersonCustomerResponse;

/**
 * 業務客戶工作台唯讀查詢。
 *
 * <p>刻意使用 JdbcTemplate 與明確 SQL，避免新增 Customer、Assignment、
 * Opportunity 等 Entity 關聯後影響既有 Auth 與 Salesperson ORM 映射。</p>
 */
@Repository
public class SalespersonCustomerRepository {

    private static final String FIND_CURRENT_CUSTOMERS_SQL = """
            SELECT
                a.assignment_id,
                a.salesperson_id,
                a.assigned_at,
                a.assignment_source_code,

                c.customer_id,
                c.customer_name,
                c.customer_phone,
                c.customer_email,
                src.source_name AS customer_source,
                c.customer_budget_min AS budget_min,
                c.customer_budget_max AS budget_max,
                CAST(NULL AS NVARCHAR(100)) AS preferred_brand,
                c.customer_preferred_model AS preferred_model,
                status.status_name AS customer_status,
                c.customer_created_at AS customer_created_at,
                c.updated_at AS customer_updated_at,
                c.customer_note AS customer_note,

                opportunity.opportunity_id,
                opportunity.stage_code,
                opportunity.status_code AS opportunity_status,
                opportunity.expected_amount,
                opportunity.quoted_amount,

                activity.activity_at AS last_contact_at,
                activity.activity_type_code AS latest_activity_type,
                activity.summary AS latest_activity_summary,
                activity.result AS latest_activity_result,

                follow_up.follow_up_id,
                follow_up.scheduled_at AS next_follow_up_at,
                follow_up.follow_up_type_code,
                follow_up.purpose AS follow_up_purpose,
                follow_up.priority_code AS follow_up_priority,
                follow_up.status_code AS follow_up_status
            FROM dbo.customer_assignments AS a
            INNER JOIN dbo.customers AS c
                ON c.customer_id = a.customer_id
            INNER JOIN dbo.customer_sources AS src
                ON src.source_id = c.source_id
            INNER JOIN dbo.customer_statuses AS status
                ON status.customer_status_id = c.customer_status_id

            OUTER APPLY (
                SELECT TOP (1)
                    o.opportunity_id,
                    o.stage_code,
                    o.status_code,
                    o.expected_amount,
                    o.quoted_amount
                FROM dbo.sales_opportunities AS o
                WHERE o.customer_id = c.customer_id
                  AND o.salesperson_id = a.salesperson_id
                ORDER BY
                    CASE
                        WHEN o.status_code = 'open' THEN 0
                        WHEN o.status_code = 'won' THEN 1
                        ELSE 2
                    END,
                    o.created_at DESC,
                    o.opportunity_id DESC
            ) AS opportunity

            OUTER APPLY (
                SELECT TOP (1)
                    sa.activity_at,
                    sa.activity_type_code,
                    sa.summary,
                    sa.result
                FROM dbo.sales_activities AS sa
                WHERE sa.customer_id = c.customer_id
                  AND sa.salesperson_id = a.salesperson_id
                ORDER BY
                    sa.activity_at DESC,
                    sa.activity_id DESC
            ) AS activity

            OUTER APPLY (
                SELECT TOP (1)
                    f.follow_up_id,
                    f.scheduled_at,
                    f.follow_up_type_code,
                    f.purpose,
                    f.priority_code,
                    f.status_code
                FROM dbo.customer_follow_ups AS f
                WHERE f.customer_id = c.customer_id
                  AND f.salesperson_id = a.salesperson_id
                  AND f.status_code = 'scheduled'
                ORDER BY
                    f.scheduled_at ASC,
                    f.follow_up_id ASC
            ) AS follow_up

            WHERE a.salesperson_id = ?
              AND a.is_current = 1
            ORDER BY
                a.assigned_at DESC,
                c.customer_id ASC
            """;

    private final JdbcTemplate jdbcTemplate;

    public SalespersonCustomerRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<SalespersonCustomerResponse> findCurrentCustomersBySalespersonId(
            String salespersonId) {

        return jdbcTemplate.query(
                FIND_CURRENT_CUSTOMERS_SQL,
                new SalespersonCustomerRowMapper(),
                salespersonId);
    }

    private static final class SalespersonCustomerRowMapper
            implements RowMapper<SalespersonCustomerResponse> {

        @Override
        public SalespersonCustomerResponse mapRow(
                ResultSet resultSet,
                int rowNumber) throws SQLException {

            return new SalespersonCustomerResponse(
                    resultSet.getString("assignment_id"),
                    resultSet.getString("salesperson_id"),
                    toLocalDateTime(resultSet.getTimestamp("assigned_at")),
                    resultSet.getString("assignment_source_code"),

                    resultSet.getString("customer_id"),
                    resultSet.getString("customer_name"),
                    resultSet.getString("customer_phone"),
                    resultSet.getString("customer_email"),
                    resultSet.getString("customer_source"),
                    resultSet.getBigDecimal("budget_min"),
                    resultSet.getBigDecimal("budget_max"),
                    resultSet.getString("preferred_brand"),
                    resultSet.getString("preferred_model"),
                    resultSet.getString("customer_status"),
                    toLocalDateTime(resultSet.getTimestamp("customer_created_at")),
                    toLocalDateTime(resultSet.getTimestamp("customer_updated_at")),
                    resultSet.getString("customer_note"),

                    resultSet.getString("opportunity_id"),
                    resultSet.getString("stage_code"),
                    resultSet.getString("opportunity_status"),
                    resultSet.getBigDecimal("expected_amount"),
                    resultSet.getBigDecimal("quoted_amount"),

                    toLocalDateTime(resultSet.getTimestamp("last_contact_at")),
                    resultSet.getString("latest_activity_type"),
                    resultSet.getString("latest_activity_summary"),
                    resultSet.getString("latest_activity_result"),

                    resultSet.getString("follow_up_id"),
                    toLocalDateTime(resultSet.getTimestamp("next_follow_up_at")),
                    resultSet.getString("follow_up_type_code"),
                    resultSet.getString("follow_up_purpose"),
                    resultSet.getString("follow_up_priority"),
                    resultSet.getString("follow_up_status"));
        }

        private static LocalDateTime toLocalDateTime(Timestamp timestamp) {
            return timestamp == null ? null : timestamp.toLocalDateTime();
        }
    }
}
