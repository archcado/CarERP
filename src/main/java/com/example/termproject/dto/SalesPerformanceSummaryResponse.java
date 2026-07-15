package com.example.termproject.dto;

import java.util.List;

public record SalesPerformanceSummaryResponse(
        String period,
        SalesPerformanceSummaryMetricsResponse summary,
        List<SalespersonPerformanceResponse> salespersons) {
}
