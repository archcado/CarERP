package com.example.termproject.service;

import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.example.termproject.dto.SalesPerformanceSummaryMetricsResponse;
import com.example.termproject.dto.SalesPerformanceSummaryResponse;
import com.example.termproject.dto.SalespersonPerformanceResponse;
import com.example.termproject.repo.SalesPerformanceRepository;
import com.example.termproject.repo.SalesPerformanceRepository.SalespersonPerformanceRow;

@Service
@Transactional(readOnly = true)
public class SalesPerformanceService {

    private final SalesPerformanceRepository salesPerformanceRepository;

    public SalesPerformanceService(
            SalesPerformanceRepository salesPerformanceRepository) {

        this.salesPerformanceRepository = salesPerformanceRepository;
    }

    public SalesPerformanceSummaryResponse getPerformanceSummary(
            String period,
            String from,
            String to) {

        SalesDateRange range = SalesDateRange.required(period, from, to);

        List<SalespersonPerformanceRow> rows =
                salesPerformanceRepository.findSalespersonPerformance(
                        range.fromDateTime(),
                        range.toExclusiveDateTime());

        List<SalespersonPerformanceResponse> salespersons = rows
                .stream()
                .map(this::toSalespersonResponse)
                .toList();

        int totalSalespersonCount = salespersons.size();
        int monthlyWonOpportunityCount = salespersons
                .stream()
                .mapToInt(SalespersonPerformanceResponse::monthlyWonOpportunityCount)
                .sum();
        long monthlyWonOpportunityAmount = salespersons
                .stream()
                .mapToLong(SalespersonPerformanceResponse::monthlyWonOpportunityAmount)
                .sum();

        SalesPerformanceSummaryMetricsResponse summary =
                new SalesPerformanceSummaryMetricsResponse(
                        totalSalespersonCount,
                        monthlyWonOpportunityCount,
                        monthlyWonOpportunityAmount,
                        null);

        return new SalesPerformanceSummaryResponse(
                range.period(),
                range.from(),
                range.toExclusive(),
                summary,
                salespersons);
    }

    private SalespersonPerformanceResponse toSalespersonResponse(
            SalespersonPerformanceRow row) {

        return new SalespersonPerformanceResponse(
                row.salespersonId(),
                row.employeeId(),
                row.employeeName(),
                row.acceptingAssignments(),
                row.currentCustomerCount(),
                row.periodAssignedCustomerCount(),
                row.monthlyWonOpportunityCount(),
                row.monthlyWonOpportunityAmount());
    }
}
