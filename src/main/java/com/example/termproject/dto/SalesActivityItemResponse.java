package com.example.termproject.dto;

import java.time.LocalDateTime;

public record SalesActivityItemResponse(
        String activityId,
        String salespersonId,
        String employeeId,
        String salespersonName,
        String customerId,
        String customerName,
        String opportunityId,
        String activityTypeCode,
        String activityTypeName,
        LocalDateTime activityAt,
        String summary,
        String result,
        String note) {
}
