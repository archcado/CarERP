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

import com.example.termproject.dto.EligibleOrderResponse;
import com.example.termproject.dto.OpportunityOrderLinkResponse;
import com.example.termproject.dto.SalesOpportunityItemResponse;

@Repository
public class SalesOpportunityRepository {

    private static final String FIND_OPPORTUNITIES_SQL = """
            SELECT
                opportunity.opportunity_id,
                opportunity.customer_id,
                opportunity.salesperson_id,
                opportunity.stage_code,
                opportunity.status_code,
                opportunity.expected_amount,
                opportunity.quoted_amount,
                opportunity.probability,
                opportunity.expected_close_date,
                opportunity.completed_at,
                opportunity.lost_at,
                opportunity.lost_stage_code,
                opportunity.closed_at,
                opportunity.lost_reason_code,
                opportunity.note,
                opportunity.created_at
            FROM dbo.sales_opportunities AS opportunity
            WHERE (? IS NULL OR opportunity.salesperson_id = ?)
              AND (? IS NULL OR opportunity.stage_code = ?)
              AND (? IS NULL OR opportunity.status_code = ?)
              AND (
                    ? IS NULL
                    OR (opportunity.created_at >= ? AND opportunity.created_at < ?)
                    OR (opportunity.completed_at >= ? AND opportunity.completed_at < ?)
                    OR (opportunity.lost_at >= ? AND opportunity.lost_at < ?)
              )
            ORDER BY
                opportunity.created_at DESC,
                opportunity.opportunity_id DESC
            """;

    private static final String FIND_OPPORTUNITY_SQL = """
            SELECT
                opportunity.opportunity_id,
                opportunity.customer_id,
                opportunity.salesperson_id,
                opportunity.stage_code,
                opportunity.status_code,
                opportunity.expected_amount,
                opportunity.quoted_amount,
                opportunity.probability,
                opportunity.expected_close_date,
                opportunity.completed_at,
                opportunity.lost_at,
                opportunity.lost_stage_code,
                opportunity.closed_at,
                opportunity.lost_reason_code,
                opportunity.note,
                opportunity.created_at
            FROM dbo.sales_opportunities AS opportunity
            WHERE opportunity.opportunity_id = ?
              AND opportunity.salesperson_id = ?
            """;

    private final JdbcTemplate jdbcTemplate;

    public SalesOpportunityRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<SalesOpportunityItemResponse> findOpportunities(
            String salespersonId,
            String stage,
            String status,
            LocalDateTime startDate,
            LocalDateTime endExclusive) {

        Timestamp startTimestamp = toTimestamp(startDate);
        Timestamp endTimestamp = toTimestamp(endExclusive);

        return jdbcTemplate.query(
                FIND_OPPORTUNITIES_SQL,
                new SalesOpportunityRowMapper(),
                salespersonId,
                salespersonId,
                stage,
                stage,
                status,
                status,
                startTimestamp,
                startTimestamp,
                endTimestamp,
                startTimestamp,
                endTimestamp,
                startTimestamp,
                endTimestamp);
    }

    public Optional<SalesOpportunityItemResponse> findByIdAndSalespersonId(
            String opportunityId,
            String salespersonId) {

        return jdbcTemplate.query(
                        FIND_OPPORTUNITY_SQL,
                        new SalesOpportunityRowMapper(),
                        opportunityId,
                        salespersonId)
                .stream()
                .findFirst();
    }

    public Optional<SalesOpportunityItemResponse> findOpenByCustomerAndSalesperson(
            String customerId,
            String salespersonId) {

        String sql = """
                SELECT TOP (1)
                    opportunity.opportunity_id,
                    opportunity.customer_id,
                    opportunity.salesperson_id,
                    opportunity.stage_code,
                    opportunity.status_code,
                    opportunity.expected_amount,
                    opportunity.quoted_amount,
                    opportunity.probability,
                    opportunity.expected_close_date,
                    opportunity.completed_at,
                    opportunity.lost_at,
                    opportunity.lost_stage_code,
                    opportunity.closed_at,
                    opportunity.lost_reason_code,
                    opportunity.note,
                    opportunity.created_at
                FROM dbo.sales_opportunities AS opportunity
                WHERE opportunity.customer_id = ?
                  AND opportunity.salesperson_id = ?
                  AND opportunity.status_code = 'open'
                ORDER BY opportunity.created_at DESC, opportunity.opportunity_id DESC
                """;

        return jdbcTemplate.query(
                        sql,
                        new SalesOpportunityRowMapper(),
                        customerId,
                        salespersonId)
                .stream()
                .findFirst();
    }

    public int insertForAssignedCustomer(
            String customerId,
            String salespersonId,
            String stageCode) {

        String sql = """
                INSERT INTO dbo.sales_opportunities (
                    customer_id, salesperson_id, stage_code, status_code,
                    probability, created_at, updated_at
                )
                SELECT ?, ?, ?, 'open', 0, SYSDATETIME(), SYSDATETIME()
                WHERE EXISTS (
                    SELECT 1
                    FROM dbo.customer_assignments AS assignment
                    WHERE assignment.customer_id = ?
                      AND assignment.salesperson_id = ?
                      AND assignment.is_current = 1
                )
                  AND NOT EXISTS (
                    SELECT 1
                    FROM dbo.sales_opportunities AS opportunity
                    WHERE opportunity.customer_id = ?
                      AND opportunity.salesperson_id = ?
                      AND opportunity.status_code = 'open'
                )
                """;

        return jdbcTemplate.update(
                sql,
                customerId, salespersonId, stageCode,
                customerId, salespersonId,
                customerId, salespersonId);
    }

    public int updateStage(
            String opportunityId,
            String salespersonId,
            String currentStage,
            String targetStage) {

        String sql = """
                UPDATE dbo.sales_opportunities
                SET stage_code = ?,
                    updated_at = SYSUTCDATETIME()
                WHERE opportunity_id = ?
                  AND salesperson_id = ?
                  AND status_code = 'open'
                  AND stage_code = ?
                """;

        return jdbcTemplate.update(
                sql,
                targetStage,
                opportunityId,
                salespersonId,
                currentStage);
    }

    /**
     * 將已完成雙方簽署的銷售合約同步為 contractSigned。
     *
     * <p>此更新只處理目前仍為 open 且位於 quotationSent 的商機，
     * 因此重複執行具備冪等性。</p>
     */
    public int syncFullySignedContracts(String salespersonId) {
        String sql = """
                UPDATE opportunity
                SET stage_code = 'contractSigned',
                    updated_at = SYSUTCDATETIME()
                FROM dbo.sales_opportunities AS opportunity
                INNER JOIN dbo.sales_opportunity_order_links AS opportunity_order
                    ON opportunity_order.opportunity_id = opportunity.opportunity_id
                INNER JOIN dbo.documents AS document_record
                    ON document_record.order_id = opportunity_order.order_id
                WHERE opportunity.status_code = 'open'
                  AND opportunity.stage_code = 'quotationSent'
                  AND (? IS NULL OR opportunity.salesperson_id = ?)
                  AND NULLIF(LTRIM(RTRIM(document_record.customer_sign)), '') IS NOT NULL
                  AND NULLIF(LTRIM(RTRIM(document_record.sale_sign)), '') IS NOT NULL
                """;

        return jdbcTemplate.update(sql, salespersonId, salespersonId);
    }

    public int syncFullySignedContract(String opportunityId) {
        String sql = """
                UPDATE opportunity
                SET stage_code = 'contractSigned',
                    updated_at = SYSUTCDATETIME()
                FROM dbo.sales_opportunities AS opportunity
                INNER JOIN dbo.sales_opportunity_order_links AS opportunity_order
                    ON opportunity_order.opportunity_id = opportunity.opportunity_id
                INNER JOIN dbo.documents AS document_record
                    ON document_record.order_id = opportunity_order.order_id
                WHERE opportunity.opportunity_id = ?
                  AND opportunity.status_code = 'open'
                  AND opportunity.stage_code = 'quotationSent'
                  AND NULLIF(LTRIM(RTRIM(document_record.customer_sign)), '') IS NOT NULL
                  AND NULLIF(LTRIM(RTRIM(document_record.sale_sign)), '') IS NOT NULL
                """;

        return jdbcTemplate.update(sql, opportunityId);
    }

    public List<EligibleOrderResponse> findEligibleOrders(
            String opportunityId,
            String salespersonId) {

        String sql = """
                SELECT
                    order_record.order_id,
                    order_record.customer_id,
                    order_record.salesperson_id,
                    order_record.order_status,
                    order_record.total_amount,
                    order_record.created_at
                FROM dbo.orders AS order_record
                INNER JOIN dbo.sales_opportunities AS opportunity
                    ON opportunity.opportunity_id = ?
                   AND opportunity.salesperson_id = ?
                WHERE opportunity.status_code = 'open'
                  AND opportunity.stage_code = 'quotationSent'
                  AND order_record.customer_id = opportunity.customer_id
                  AND order_record.salesperson_id = opportunity.salesperson_id
                  AND order_record.order_status <> 'CANCELLED'
                  AND NOT EXISTS (
                        SELECT 1
                        FROM dbo.sales_opportunity_order_links AS existing_opportunity_link
                        WHERE existing_opportunity_link.opportunity_id = opportunity.opportunity_id
                  )
                  AND NOT EXISTS (
                        SELECT 1
                        FROM dbo.sales_opportunity_order_links AS existing_order_link
                        WHERE existing_order_link.order_id = order_record.order_id
                  )
                ORDER BY order_record.created_at DESC, order_record.order_id DESC
                """;

        return jdbcTemplate.query(
                sql,
                new EligibleOrderRowMapper(),
                opportunityId,
                salespersonId);
    }

    public Optional<EligibleOrderResponse> findEligibleOrder(
            String opportunityId,
            String salespersonId,
            String orderId) {

        return findEligibleOrders(opportunityId, salespersonId).stream()
                .filter(order -> order.orderId().equalsIgnoreCase(orderId))
                .findFirst();
    }

    public int insertOrderLink(
            String opportunityId,
            String orderId,
            String linkedByEmployeeId) {

        String sql = """
                INSERT INTO dbo.sales_opportunity_order_links
                    (opportunity_id, order_id, linked_by_employee_id)
                VALUES (?, ?, ?)
                """;

        return jdbcTemplate.update(
                sql,
                opportunityId,
                orderId,
                linkedByEmployeeId);
    }

    public Optional<OpportunityOrderLinkResponse> findOrderLink(
            String opportunityId,
            String salespersonId) {

        String sql = """
                SELECT
                    opportunity_order.opportunity_id,
                    opportunity_order.order_id,
                    order_record.order_status,
                    opportunity_order.linked_by_employee_id,
                    opportunity_order.linked_at,
                    CASE
                        WHEN NULLIF(LTRIM(RTRIM(document_record.customer_sign)), '') IS NOT NULL
                        THEN CAST(1 AS BIT)
                        ELSE CAST(0 AS BIT)
                    END AS customer_signed,
                    CASE
                        WHEN NULLIF(LTRIM(RTRIM(document_record.sale_sign)), '') IS NOT NULL
                        THEN CAST(1 AS BIT)
                        ELSE CAST(0 AS BIT)
                    END AS sale_signed
                FROM dbo.sales_opportunity_order_links AS opportunity_order
                INNER JOIN dbo.sales_opportunities AS opportunity
                    ON opportunity.opportunity_id = opportunity_order.opportunity_id
                INNER JOIN dbo.orders AS order_record
                    ON order_record.order_id = opportunity_order.order_id
                LEFT JOIN dbo.documents AS document_record
                    ON document_record.order_id = opportunity_order.order_id
                WHERE opportunity_order.opportunity_id = ?
                  AND opportunity.salesperson_id = ?
                """;

        return jdbcTemplate.query(
                        sql,
                        new OpportunityOrderLinkRowMapper(),
                        opportunityId,
                        salespersonId)
                .stream()
                .findFirst();
    }

    private Timestamp toTimestamp(LocalDateTime value) {
        return value == null ? null : Timestamp.valueOf(value);
    }

    private static final class SalesOpportunityRowMapper
            implements RowMapper<SalesOpportunityItemResponse> {

        @Override
        public SalesOpportunityItemResponse mapRow(
                ResultSet resultSet,
                int rowNum) throws SQLException {

            return new SalesOpportunityItemResponse(
                    resultSet.getString("opportunity_id"),
                    resultSet.getString("customer_id"),
                    resultSet.getString("salesperson_id"),
                    resultSet.getString("stage_code"),
                    resultSet.getString("status_code"),
                    resultSet.getBigDecimal("expected_amount"),
                    resultSet.getBigDecimal("quoted_amount"),
                    resultSet.getBigDecimal("probability"),
                    toLocalDate(resultSet.getDate("expected_close_date")),
                    toLocalDateTime(resultSet.getTimestamp("completed_at")),
                    toLocalDateTime(resultSet.getTimestamp("lost_at")),
                    resultSet.getString("lost_stage_code"),
                    toLocalDateTime(resultSet.getTimestamp("closed_at")),
                    resultSet.getString("lost_reason_code"),
                    resultSet.getString("note"),
                    toLocalDateTime(resultSet.getTimestamp("created_at")));
        }
    }

    private static final class EligibleOrderRowMapper
            implements RowMapper<EligibleOrderResponse> {

        @Override
        public EligibleOrderResponse mapRow(
                ResultSet resultSet,
                int rowNum) throws SQLException {

            return new EligibleOrderResponse(
                    resultSet.getString("order_id"),
                    resultSet.getString("customer_id"),
                    resultSet.getString("salesperson_id"),
                    resultSet.getString("order_status"),
                    resultSet.getBigDecimal("total_amount"),
                    toLocalDateTime(resultSet.getTimestamp("created_at")));
        }
    }

    private static final class OpportunityOrderLinkRowMapper
            implements RowMapper<OpportunityOrderLinkResponse> {

        @Override
        public OpportunityOrderLinkResponse mapRow(
                ResultSet resultSet,
                int rowNum) throws SQLException {

            boolean customerSigned = resultSet.getBoolean("customer_signed");
            boolean saleSigned = resultSet.getBoolean("sale_signed");

            return new OpportunityOrderLinkResponse(
                    resultSet.getString("opportunity_id"),
                    resultSet.getString("order_id"),
                    resultSet.getString("order_status"),
                    resultSet.getString("linked_by_employee_id"),
                    toLocalDateTime(resultSet.getTimestamp("linked_at")),
                    customerSigned,
                    saleSigned,
                    customerSigned && saleSigned);
        }
    }

    private static LocalDate toLocalDate(Date date) {
        return date == null ? null : date.toLocalDate();
    }

    private static LocalDateTime toLocalDateTime(Timestamp timestamp) {
        return timestamp == null ? null : timestamp.toLocalDateTime();
    }
}
