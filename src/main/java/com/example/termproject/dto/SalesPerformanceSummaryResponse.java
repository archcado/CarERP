package com.example.termproject.dto;

import java.time.LocalDate;
import java.util.List;

public record SalesPerformanceSummaryResponse(
        String period,
        LocalDate from,
        LocalDate to,
        SalesPerformanceSummaryMetricsResponse summary,
        List<SalespersonPerformanceResponse> salespersons) {
}
