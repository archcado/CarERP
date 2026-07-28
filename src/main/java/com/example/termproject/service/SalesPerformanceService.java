package com.example.termproject.service;

import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.example.termproject.dto.SalesPerformanceSummaryMetricsResponse;
import com.example.termproject.dto.SalesPerformanceSummaryResponse;
import com.example.termproject.dto.SalespersonPerformanceResponse;
import com.example.termproject.repo.SalesPerformanceRepository;
import com.example.termproject.repo.SalesPerformanceRepository.SalespersonPerformanceRow;
import com.example.termproject.repo.SalesOpportunityRepository;

@Service
@Transactional(readOnly = true)
public class SalesPerformanceService {

    private final SalesPerformanceRepository salesPerformanceRepository;
    private final SalesOpportunityRepository salesOpportunityRepository;

    public SalesPerformanceService(
            SalesPerformanceRepository salesPerformanceRepository,
            SalesOpportunityRepository salesOpportunityRepository) {

        this.salesPerformanceRepository = salesPerformanceRepository;
        this.salesOpportunityRepository = salesOpportunityRepository;
    }

    @Transactional
    public SalesPerformanceSummaryResponse getPerformanceSummary(
            String period,
            String from,
            String to) {

        SalesDateRange range = SalesDateRange.required(period, from, to);

        // 業務清單與漏斗都必須先執行同一套合約／交車轉換，
        // 避免先開啟哪一個頁面就看到不同的成交數據。
        salesOpportunityRepository.syncFullySignedContracts(null);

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
