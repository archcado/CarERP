package com.example.termproject.dto;

public record SalesPerformanceSummaryMetricsResponse(
        int totalSalespersonCount,
        int monthlyWonOpportunityCount,
        long monthlyWonOpportunityAmount,
        Long monthlyTotalCommission) {
}
