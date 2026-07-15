package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

public record SalesOpportunityItemResponse(
        String opportunityId,
        String customerId,
        String ownerSalespersonId,
        String stage,
        String status,
        BigDecimal expectedAmount,
        BigDecimal quotedAmount,
        BigDecimal probability,
        LocalDate expectedCloseDate,
        LocalDateTime completedAt,
        LocalDateTime lostAt,
        String lostStage,
        LocalDateTime closedAt,
        String lostReasonCode,
        String note,
        LocalDateTime createdAt) {
}
