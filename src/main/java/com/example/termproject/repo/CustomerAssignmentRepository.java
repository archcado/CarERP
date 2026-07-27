package com.example.termproject.repo;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import com.example.termproject.dto.CustomerAssignmentResponse;
import com.example.termproject.dto.CustomerAssignmentSummaryResponse;
import com.example.termproject.dto.UnassignedCustomerResponse;

@Repository
public class CustomerAssignmentRepository {

    private static final String ASSIGNMENT_SELECT = """
            SELECT
                a.assignment_id,
                a.customer_id,
                c.customer_name,
                a.salesperson_id,
                e.employee_name AS salesperson_name,
                a.assignment_source_code,
                a.assigned_at,
                a.unassigned_at,
                a.is_current,
                a.note
            FROM dbo.customer_assignments AS a
            INNER JOIN dbo.customers AS c ON c.customer_id = a.customer_id
            INNER JOIN dbo.salespersons AS s ON s.salesperson_id = a.salesperson_id
            INNER JOIN dbo.employees AS e ON e.employee_id = s.employee_id
            """;

    private static final String FIND_UNASSIGNED_SQL = """
            SELECT
                c.customer_id,
                c.customer_name,
                c.customer_phone,
                cs.source_name AS customer_source,
                CAST(NULL AS VARCHAR(100)) AS preferred_brand,
                c.customer_preferred_model AS preferred_model,
                c.customer_created_at AS created_at
            FROM dbo.customers AS c
            LEFT JOIN dbo.customer_sources AS cs
                ON cs.source_id = c.source_id
            WHERE c.customer_is_deleted = 0
              AND NOT EXISTS (
                SELECT 1
                FROM dbo.customer_assignments AS ca
                WHERE ca.customer_id = c.customer_id
                  AND ca.is_current = 1
            )
            ORDER BY c.customer_created_at ASC, c.customer_id ASC
            """;

    private static final String INSERT_SQL = """
            INSERT INTO dbo.customer_assignments (
                customer_id,
                salesperson_id,
                assignment_source_code,
                assigned_at,
                is_current,
                note,
                created_at
            )
            OUTPUT inserted.assignment_id
            VALUES (?, ?, ?, GETDATE(), 1, ?, GETDATE())
            """;

    private static final String SUMMARY_SQL = """
            SELECT
                COUNT_BIG(DISTINCT c.customer_id) AS total_customers,
                COUNT_BIG(DISTINCT CASE
                    WHEN ca.customer_id IS NOT NULL THEN c.customer_id
                END) AS assigned_customers,
                COUNT_BIG(DISTINCT CASE
                    WHEN ca.customer_id IS NULL THEN c.customer_id
                END) AS unassigned_customers
            FROM dbo.customers AS c
            LEFT JOIN dbo.customer_assignments AS ca
                ON ca.customer_id = c.customer_id
               AND ca.is_current = 1
            WHERE c.customer_is_deleted = 0
            """;

    private final JdbcTemplate jdbcTemplate;
    private final AssignmentRowMapper assignmentRowMapper = new AssignmentRowMapper();

    public CustomerAssignmentRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<UnassignedCustomerResponse> findUnassignedCustomers() {
        return jdbcTemplate.query(FIND_UNASSIGNED_SQL, (rs, rowNum) ->
                new UnassignedCustomerResponse(
                        rs.getString("customer_id"),
                        rs.getString("customer_name"),
                        rs.getString("customer_phone"),
                        rs.getString("customer_source"),
                        rs.getString("preferred_brand"),
                        rs.getString("preferred_model"),
                        toLocalDateTime(rs.getTimestamp("created_at"))));
    }

    public CustomerAssignmentSummaryResponse getSummary() {
        return jdbcTemplate.queryForObject(
                SUMMARY_SQL,
                (rs, rowNum) -> new CustomerAssignmentSummaryResponse(
                        rs.getLong("total_customers"),
                        rs.getLong("assigned_customers"),
                        rs.getLong("unassigned_customers")));
    }

    public List<CustomerAssignmentResponse> findAssignments(
            String salespersonId,
            String customerId) {
        StringBuilder sql = new StringBuilder(ASSIGNMENT_SELECT).append(" WHERE 1 = 1 ");
        List<Object> parameters = new java.util.ArrayList<>();
        if (salespersonId != null) {
            sql.append(" AND a.salesperson_id = ? ");
            parameters.add(salespersonId);
        }
        if (customerId != null) {
            sql.append(" AND a.customer_id = ? ");
            parameters.add(customerId);
        }
        sql.append(" ORDER BY a.assigned_at DESC, a.assignment_id DESC ");
        return jdbcTemplate.query(sql.toString(), assignmentRowMapper, parameters.toArray());
    }

    public Optional<CustomerAssignmentResponse> findById(String assignmentId) {
        List<CustomerAssignmentResponse> results = jdbcTemplate.query(
                ASSIGNMENT_SELECT + " WHERE a.assignment_id = ? ",
                assignmentRowMapper,
                assignmentId);
        return results.stream().findFirst();
    }

    public boolean customerExists(String customerId) {
        return count("SELECT COUNT(1) FROM dbo.customers WHERE customer_id = ?", customerId) > 0;
    }

    public boolean assignmentSourceExists(String sourceCode) {
        return count("""
                SELECT COUNT(1)
                FROM dbo.assignment_sources
                WHERE assignment_source_code = ?
                """, sourceCode) > 0;
    }

    public Optional<String> findDefaultAssignmentSourceCode() {
        List<String> codes = jdbcTemplate.query(
                """
                        SELECT TOP (1) assignment_source_code
                        FROM dbo.assignment_sources
                        ORDER BY
                            CASE
                                WHEN assignment_source_code = 'manualAdjust' THEN 0
                                ELSE 1
                            END,
                            assignment_source_code ASC
                        """,
                (rs, rowNum) -> rs.getString("assignment_source_code"));
        return codes.stream().findFirst();
    }

    public boolean salespersonAcceptsAssignments(String salespersonId) {
        return count("""
                SELECT COUNT(1)
                FROM dbo.salespersons AS s
                INNER JOIN dbo.employees AS e ON e.employee_id = s.employee_id
                WHERE s.salesperson_id = ?
                  AND s.accepting_assignments = 1
                  AND e.employment_status = 'ACTIVE'
                """, salespersonId) > 0;
    }

    public Optional<CustomerAssignmentResponse> findCurrentByCustomerId(String customerId) {
        List<CustomerAssignmentResponse> results = jdbcTemplate.query(
                ASSIGNMENT_SELECT + " WHERE a.customer_id = ? AND a.is_current = 1 ",
                assignmentRowMapper,
                customerId);
        return results.stream().findFirst();
    }

    public String insert(String customerId, String salespersonId, String sourceCode, String note) {
        return jdbcTemplate.queryForObject(
                INSERT_SQL,
                String.class,
                customerId,
                salespersonId,
                sourceCode,
                note);
    }

    /**
     * 將目前分配同步到客戶主檔，避免客戶管理仍顯示「待分配業務」。
     */
    public int updateCustomerAssignee(String customerId, String salespersonId) {
        return jdbcTemplate.update("""
                UPDATE dbo.customers
                SET assigned_salesperson_id = ?,
                    updated_at = SYSUTCDATETIME()
                WHERE customer_id = ?
                  AND customer_is_deleted = 0
                """, salespersonId, customerId);
    }

    public int endCurrentAssignment(String assignmentId, String reason) {
        return jdbcTemplate.update("""
                UPDATE dbo.customer_assignments
                SET is_current = 0,
                    unassigned_at = GETDATE(),
                    note = CASE
                        WHEN ? IS NULL THEN note
                        WHEN note IS NULL OR LTRIM(RTRIM(note)) = '' THEN ?
                        ELSE CONCAT(note, N'；重新分配原因：', ?)
                    END
                WHERE assignment_id = ?
                  AND is_current = 1
                """, reason, reason, reason, assignmentId);
    }

    private int count(String sql, String value) {
        Integer result = jdbcTemplate.queryForObject(sql, Integer.class, value);
        return result == null ? 0 : result;
    }

    private static LocalDateTime toLocalDateTime(Timestamp timestamp) {
        return timestamp == null ? null : timestamp.toLocalDateTime();
    }

    private static final class AssignmentRowMapper
            implements RowMapper<CustomerAssignmentResponse> {
        @Override
        public CustomerAssignmentResponse mapRow(ResultSet rs, int rowNum)
                throws SQLException {
            return new CustomerAssignmentResponse(
                    rs.getString("assignment_id"),
                    rs.getString("customer_id"),
                    rs.getString("customer_name"),
                    rs.getString("salesperson_id"),
                    rs.getString("salesperson_name"),
                    rs.getString("assignment_source_code"),
                    toLocalDateTime(rs.getTimestamp("assigned_at")),
                    toLocalDateTime(rs.getTimestamp("unassigned_at")),
                    rs.getBoolean("is_current"),
                    rs.getString("note"));
        }
    }
}
