package com.example.termproject.dto;

import java.time.LocalDateTime;

public record CustomerAssignmentResponse(
        String assignmentId,
        String customerId,
        String customerName,
        String salespersonId,
        String salespersonName,
        String assignmentSource,
        LocalDateTime assignedAt,
        LocalDateTime endedAt,
        Boolean current,
        String note) {
}
