package com.example.termproject.repo;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import com.example.termproject.dto.CompleteFollowUpRequest;
import com.example.termproject.dto.CreateFollowUpRequest;
import com.example.termproject.dto.FollowUpResponse;
import com.example.termproject.dto.UpdateFollowUpRequest;

@Repository
public class FollowUpRepository {

    public record OpportunityStageSnapshot(
            String stageCode,
            int sortOrder,
            String statusCode) {
    }

    private static final String BASE_SELECT = """
            SELECT
                f.follow_up_id,
                f.customer_id,
                f.opportunity_id,
                f.salesperson_id,
                f.scheduled_at,
                f.follow_up_type_code,
                f.purpose,
                f.priority_code,
                f.status_code,
                f.completed_at,
                f.cancelled_at,
                f.result,
                f.completion_summary,
                f.note,
                f.created_at,
                f.updated_at
            FROM dbo.customer_follow_ups AS f
            """;

    private static final String FIND_BY_ID_SQL =
            BASE_SELECT + """
            WHERE f.follow_up_id = ?
              AND f.salesperson_id = ?
            """;

    private static final String CREATE_SQL = """
            INSERT INTO dbo.customer_follow_ups (
                customer_id,
                opportunity_id,
                salesperson_id,
                scheduled_at,
                follow_up_type_code,
                purpose,
                priority_code,
                status_code,
                note,
                created_at,
                updated_at
            )
            OUTPUT inserted.follow_up_id
            VALUES (?, ?, ?, ?, ?, ?, ?, 'scheduled', ?, GETDATE(), GETDATE())
            """;

    private static final String UPDATE_SQL = """
            UPDATE dbo.customer_follow_ups
            SET
                scheduled_at = ?,
                follow_up_type_code = ?,
                purpose = ?,
                priority_code = ?,
                note = ?,
                updated_at = GETDATE()
            WHERE follow_up_id = ?
              AND salesperson_id = ?
              AND status_code = 'scheduled'
            """;

    private static final String COMPLETE_SQL = """
            UPDATE dbo.customer_follow_ups
            SET
                status_code = 'completed',
                completed_at = GETDATE(),
                cancelled_at = NULL,
                result = ?,
                completion_summary = ?,
                note = CASE
                    WHEN ? IS NULL THEN note
                    ELSE ?
                END,
                updated_at = GETDATE()
            WHERE follow_up_id = ?
              AND salesperson_id = ?
              AND status_code = 'scheduled'
            """;

    private static final String CANCEL_SQL = """
            UPDATE dbo.customer_follow_ups
            SET
                status_code = 'cancelled',
                cancelled_at = GETDATE(),
                completed_at = NULL,
                updated_at = GETDATE()
            WHERE follow_up_id = ?
              AND salesperson_id = ?
              AND status_code = 'scheduled'
            """;

    private static final String CREATE_ACTIVITY_SQL = """
            INSERT INTO dbo.sales_activities (
                customer_id,
                salesperson_id,
                opportunity_id,
                activity_type_code,
                activity_at,
                summary,
                result,
                note,
                created_at
            )
            VALUES (?, ?, ?, ?, GETDATE(), ?, ?, ?, GETDATE())
            """;

    private final JdbcTemplate jdbcTemplate;
    private final FollowUpRowMapper rowMapper = new FollowUpRowMapper();

    public FollowUpRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<FollowUpResponse> findBySalespersonId(String salespersonId) {
        return findBySalespersonId(salespersonId, null, null, null);
    }

    public List<FollowUpResponse> findBySalespersonId(
            String salespersonId,
            LocalDateTime fromDateTime,
            LocalDateTime toDateTime,
            String status) {

        StringBuilder sql = new StringBuilder(BASE_SELECT)
                .append("WHERE f.salesperson_id = ?\n");
        List<Object> parameters = new ArrayList<>();
        parameters.add(salespersonId);

        if (fromDateTime != null && toDateTime != null) {
            sql.append("  AND f.scheduled_at >= ?\n")
                    .append("  AND f.scheduled_at < ?\n");
            parameters.add(Timestamp.valueOf(fromDateTime));
            parameters.add(Timestamp.valueOf(toDateTime));
        }
        if (status != null) {
            sql.append("  AND f.status_code = ?\n");
            parameters.add(status);
        }
        sql.append("""
                ORDER BY
                    CASE f.status_code
                        WHEN 'scheduled' THEN 0
                        WHEN 'completed' THEN 1
                        WHEN 'cancelled' THEN 2
                        ELSE 3
                    END,
                    f.scheduled_at ASC,
                    f.follow_up_id ASC
                """);

        return jdbcTemplate.query(
                sql.toString(),
                rowMapper,
                parameters.toArray());
    }

    public Optional<FollowUpResponse> findByIdAndSalespersonId(
            String followUpId,
            String salespersonId) {

        List<FollowUpResponse> results = jdbcTemplate.query(
                FIND_BY_ID_SQL,
                rowMapper,
                followUpId,
                salespersonId);

        return results.stream().findFirst();
    }

    public boolean salespersonExists(String salespersonId) {
        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(1)
                FROM dbo.salespersons
                WHERE salesperson_id = ?
                """,
                Integer.class,
                salespersonId);

        return count != null && count > 0;
    }

    public boolean hasCurrentAssignment(
            String customerId,
            String salespersonId) {

        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(1)
                FROM dbo.customer_assignments
                WHERE customer_id = ?
                  AND salesperson_id = ?
                  AND is_current = 1
                """,
                Integer.class,
                customerId,
                salespersonId);

        return count != null && count > 0;
    }

    public boolean opportunityBelongsToCustomer(
            String opportunityId,
            String customerId,
            String salespersonId) {

        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(1)
                FROM dbo.sales_opportunities
                WHERE opportunity_id = ?
                  AND customer_id = ?
                  AND salesperson_id = ?
                """,
                Integer.class,
                opportunityId,
                customerId,
                salespersonId);

        return count != null && count > 0;
    }

    public Optional<OpportunityStageSnapshot> findOpportunityStage(
            String opportunityId,
            String customerId,
            String salespersonId) {

        List<OpportunityStageSnapshot> results = jdbcTemplate.query(
                """
                SELECT
                    opportunity.stage_code,
                    stage.sort_order,
                    opportunity.status_code
                FROM dbo.sales_opportunities AS opportunity
                INNER JOIN dbo.sales_stages AS stage
                    ON stage.stage_code = opportunity.stage_code
                WHERE opportunity.opportunity_id = ?
                  AND opportunity.customer_id = ?
                  AND opportunity.salesperson_id = ?
                """,
                (resultSet, rowNumber) -> new OpportunityStageSnapshot(
                        resultSet.getString("stage_code"),
                        resultSet.getInt("sort_order"),
                        resultSet.getString("status_code")),
                opportunityId,
                customerId,
                salespersonId);

        return results.stream().findFirst();
    }

    public Optional<Integer> findActiveStageSortOrder(String stageCode) {
        List<Integer> results = jdbcTemplate.query(
                """
                SELECT sort_order
                FROM dbo.sales_stages
                WHERE stage_code = ?
                  AND is_active = 1
                """,
                (resultSet, rowNumber) -> resultSet.getInt("sort_order"),
                stageCode);

        return results.stream().findFirst();
    }

    public int advanceOpportunityStage(
            String opportunityId,
            String customerId,
            String salespersonId,
            String currentStageCode,
            String nextStageCode) {

        return jdbcTemplate.update(
                """
                UPDATE dbo.sales_opportunities
                SET
                    stage_code = ?,
                    updated_at = GETDATE()
                WHERE opportunity_id = ?
                  AND customer_id = ?
                  AND salesperson_id = ?
                  AND stage_code = ?
                  AND status_code = 'open'
                """,
                nextStageCode,
                opportunityId,
                customerId,
                salespersonId,
                currentStageCode);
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

    public boolean priorityExists(String priorityCode) {
        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(1)
                FROM dbo.follow_up_priorities
                WHERE priority_code = ?
                """,
                Integer.class,
                priorityCode);

        return count != null && count > 0;
    }

    public boolean hasAnotherScheduledFollowUp(
            String customerId,
            String salespersonId,
            String excludedFollowUpId) {

        if (excludedFollowUpId == null) {
            Integer count = jdbcTemplate.queryForObject(
                    """
                    SELECT COUNT(1)
                    FROM dbo.customer_follow_ups
                    WHERE customer_id = ?
                      AND salesperson_id = ?
                      AND status_code = 'scheduled'
                    """,
                    Integer.class,
                    customerId,
                    salespersonId);

            return count != null && count > 0;
        }

        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(1)
                FROM dbo.customer_follow_ups
                WHERE customer_id = ?
                  AND salesperson_id = ?
                  AND status_code = 'scheduled'
                  AND follow_up_id <> ?
                """,
                Integer.class,
                customerId,
                salespersonId,
                excludedFollowUpId);

        return count != null && count > 0;
    }

    public String create(
            String salespersonId,
            CreateFollowUpRequest request,
            String customerId,
            String opportunityId,
            String followUpType,
            String purpose,
            String priority,
            String note) {

        return jdbcTemplate.queryForObject(
                CREATE_SQL,
                String.class,
                customerId,
                opportunityId,
                salespersonId,
                request.scheduledAt(),
                followUpType,
                purpose,
                priority,
                note);
    }

    public int updateScheduled(
            String salespersonId,
            String followUpId,
            UpdateFollowUpRequest request,
            String followUpType,
            String purpose,
            String priority,
            String note) {

        return jdbcTemplate.update(
                UPDATE_SQL,
                request.scheduledAt(),
                followUpType,
                purpose,
                priority,
                note,
                followUpId,
                salespersonId);
    }

    public int complete(
            String salespersonId,
            String followUpId,
            CompleteFollowUpRequest request,
            String result,
            String completionSummary,
            String note) {

        return jdbcTemplate.update(
                COMPLETE_SQL,
                result,
                completionSummary,
                note,
                note,
                followUpId,
                salespersonId);
    }

    public int cancel(
            String salespersonId,
            String followUpId) {

        return jdbcTemplate.update(
                CANCEL_SQL,
                followUpId,
                salespersonId);
    }

    public void createActivityFromCompletedFollowUp(
            FollowUpResponse followUp,
            String result,
            String completionSummary,
            String note) {

        jdbcTemplate.update(
                CREATE_ACTIVITY_SQL,
                followUp.customerId(),
                followUp.salespersonId(),
                followUp.opportunityId(),
                followUp.followUpType(),
                completionSummary,
                result,
                note);
    }

    private static final class FollowUpRowMapper
            implements RowMapper<FollowUpResponse> {

        @Override
        public FollowUpResponse mapRow(
                ResultSet resultSet,
                int rowNumber) throws SQLException {

            return new FollowUpResponse(
                    resultSet.getString("follow_up_id"),
                    resultSet.getString("customer_id"),
                    resultSet.getString("opportunity_id"),
                    resultSet.getString("salesperson_id"),
                    toLocalDateTime(resultSet.getTimestamp("scheduled_at")),
                    resultSet.getString("follow_up_type_code"),
                    resultSet.getString("purpose"),
                    resultSet.getString("priority_code"),
                    resultSet.getString("status_code"),
                    toLocalDateTime(resultSet.getTimestamp("completed_at")),
                    toLocalDateTime(resultSet.getTimestamp("cancelled_at")),
                    resultSet.getString("result"),
                    resultSet.getString("completion_summary"),
                    resultSet.getString("note"),
                    toLocalDateTime(resultSet.getTimestamp("created_at")),
                    toLocalDateTime(resultSet.getTimestamp("updated_at")));
        }

        private static LocalDateTime toLocalDateTime(Timestamp timestamp) {
            return timestamp == null ? null : timestamp.toLocalDateTime();
        }
    }
}
