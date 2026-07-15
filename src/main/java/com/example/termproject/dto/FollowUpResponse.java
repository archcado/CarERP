package com.example.termproject.dto;

import java.time.LocalDateTime;

/**
 * 與 customer-follow-ups.json / vw_customer_follow_ups_frontend
 * 欄位命名保持一致。
 */
public record FollowUpResponse(
        String followUpId,
        String customerId,
        String opportunityId,
        String salespersonId,
        LocalDateTime scheduledAt,
        String followUpType,
        String purpose,
        String priority,
        String status,
        LocalDateTime completedAt,
        LocalDateTime cancelledAt,
        String result,
        String completionSummary,
        String note,
        LocalDateTime createdAt,
        LocalDateTime updatedAt) {
}
