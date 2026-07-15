package com.example.termproject.repo;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.List;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import com.example.termproject.dto.SalesActivityItemResponse;

@Repository
public class SalesActivityRepository {

    private static final String BASE_FROM_AND_WHERE = """
            FROM dbo.sales_activities AS activity
            INNER JOIN dbo.salespersons AS salesperson
                ON salesperson.salesperson_id = activity.salesperson_id
            INNER JOIN dbo.employees AS employee
                ON employee.employee_id = salesperson.employee_id
            INNER JOIN dbo.customers AS customer
                ON customer.customer_id = activity.customer_id
            INNER JOIN dbo.activity_types AS activity_type
                ON activity_type.activity_type_code = activity.activity_type_code
            WHERE (? IS NULL OR activity.salesperson_id = ?)
              AND (? IS NULL OR activity.customer_id = ?)
              AND (? IS NULL OR activity.activity_type_code = ?)
              AND (? IS NULL OR activity.activity_at >= ?)
              AND (? IS NULL OR activity.activity_at < ?)
            """;

    private static final String FIND_ACTIVITIES_SQL = """
            SELECT
                activity.activity_id,
                activity.salesperson_id,
                salesperson.employee_id,
                employee.employee_name,
                activity.customer_id,
                customer.customer_name,
                activity.opportunity_id,
                activity.activity_type_code,
                activity_type.activity_type_name,
                activity.activity_at,
                activity.summary,
                activity.result,
                activity.note
            """
            + BASE_FROM_AND_WHERE
            + """
            ORDER BY
                activity.activity_at DESC,
                activity.activity_id DESC
            OFFSET ? ROWS FETCH NEXT ? ROWS ONLY
            """;

    private static final String COUNT_ACTIVITIES_SQL = """
            SELECT COUNT(1)
            """
            + BASE_FROM_AND_WHERE;

    private final JdbcTemplate jdbcTemplate;

    public SalesActivityRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<SalesActivityItemResponse> findActivities(
            String salespersonId,
            String customerId,
            String activityTypeCode,
            LocalDateTime fromDateTime,
            LocalDateTime toDateTime,
            int page,
            int size) {

        int offset = page * size;
        return jdbcTemplate.query(
                FIND_ACTIVITIES_SQL,
                new SalesActivityRowMapper(),
                salespersonId,
                salespersonId,
                customerId,
                customerId,
                activityTypeCode,
                activityTypeCode,
                fromDateTime,
                fromDateTime,
                toDateTime,
                toDateTime,
                offset,
                size);
    }

    public long countActivities(
            String salespersonId,
            String customerId,
            String activityTypeCode,
            LocalDateTime fromDateTime,
            LocalDateTime toDateTime) {

        Integer count = jdbcTemplate.queryForObject(
                COUNT_ACTIVITIES_SQL,
                Integer.class,
                salespersonId,
                salespersonId,
                customerId,
                customerId,
                activityTypeCode,
                activityTypeCode,
                fromDateTime,
                fromDateTime,
                toDateTime,
                toDateTime);

        return count == null ? 0L : count.longValue();
    }

    public boolean activityTypeExists(String activityTypeCode) {
        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(1)
                FROM dbo.activity_types
                WHERE activity_type_code = ?
                  AND is_active = 1
                """,
                Integer.class,
                activityTypeCode);

        return count != null && count > 0;
    }

    private static final class SalesActivityRowMapper
            implements RowMapper<SalesActivityItemResponse> {

        @Override
        public SalesActivityItemResponse mapRow(
                ResultSet resultSet,
                int rowNum) throws SQLException {

            return new SalesActivityItemResponse(
                    resultSet.getString("activity_id"),
                    resultSet.getString("salesperson_id"),
                    resultSet.getString("employee_id"),
                    resultSet.getString("employee_name"),
                    resultSet.getString("customer_id"),
                    resultSet.getString("customer_name"),
                    resultSet.getString("opportunity_id"),
                    resultSet.getString("activity_type_code"),
                    resultSet.getString("activity_type_name"),
                    toLocalDateTime(resultSet.getTimestamp("activity_at")),
                    resultSet.getString("summary"),
                    resultSet.getString("result"),
                    resultSet.getString("note"));
        }

        private static LocalDateTime toLocalDateTime(Timestamp timestamp) {
            return timestamp == null ? null : timestamp.toLocalDateTime();
        }
    }
}
