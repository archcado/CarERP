package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 業務客戶工作台的唯讀資料。
 *
 * <p>此 DTO 整合目前有效的客戶分配、客戶基本資料、主要商機、
 * 最近活動與下一筆待處理追蹤，供 salesperson-customers 頁面使用。</p>
 */
public record SalespersonCustomerResponse(
        String assignmentId,
        String salespersonId,
        LocalDateTime assignedAt,
        String assignmentSource,

        String customerId,
        String name,
        String phone,
        String email,
        String customerSource,
        BigDecimal budgetMin,
        BigDecimal budgetMax,
        String preferredBrand,
        String preferredModel,
        String customerStatus,
        LocalDateTime createdAt,
        LocalDateTime updatedAt,
        String note,

        String opportunityId,
        String stage,
        String opportunityStatus,
        BigDecimal expectedAmount,
        BigDecimal quotedAmount,

        LocalDateTime lastContactAt,
        String latestActivityType,
        String latestActivitySummary,
        String latestActivityResult,

        String followUpId,
        LocalDateTime nextFollowUpAt,
        String followUpType,
        String followUpPurpose,
        String followUpPriority,
        String followUpStatus) {
}
