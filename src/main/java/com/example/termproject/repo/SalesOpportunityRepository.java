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

        String sql = """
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

        return jdbcTemplate.query(
                        sql,
                        new SalesOpportunityRowMapper(),
                        opportunityId,
                        salespersonId)
                .stream()
                .findFirst();
    }

    public int updateStage(
            String opportunityId,
            String salespersonId,
            String stage) {

        String sql = """
                UPDATE dbo.sales_opportunities
                SET stage_code = ?,
                    updated_at = SYSUTCDATETIME()
                WHERE opportunity_id = ?
                  AND salesperson_id = ?
                  AND status_code = 'open'
                """;

        return jdbcTemplate.update(
                sql,
                stage,
                opportunityId,
                salespersonId);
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

        private static LocalDate toLocalDate(Date date) {
            return date == null ? null : date.toLocalDate();
        }

        private static LocalDateTime toLocalDateTime(Timestamp timestamp) {
            return timestamp == null ? null : timestamp.toLocalDateTime();
        }
    }
}
