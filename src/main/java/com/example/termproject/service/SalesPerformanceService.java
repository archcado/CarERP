package com.example.termproject.service;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeParseException;
import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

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

    public SalesPerformanceSummaryResponse getPerformanceSummary(String period) {
        String normalizedPeriod = normalizePeriod(period);
        YearMonth yearMonth = YearMonth.parse(normalizedPeriod);
        LocalDate startDate = yearMonth.atDay(1);
        LocalDate endExclusiveDate = yearMonth.plusMonths(1).atDay(1);

        LocalDateTime startDateTime = startDate.atStartOfDay();
        LocalDateTime endExclusiveDateTime = endExclusiveDate.atStartOfDay();

        List<SalespersonPerformanceRow> rows =
                salesPerformanceRepository.findSalespersonPerformance(
                        startDateTime,
                        endExclusiveDateTime);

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
                normalizedPeriod,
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
                row.monthlyWonOpportunityCount(),
                row.monthlyWonOpportunityAmount());
    }

    private String normalizePeriod(String period) {
        if (period == null || period.trim().isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "period is required");
        }

        String normalizedPeriod = period.trim();
        if (!normalizedPeriod.matches("^\\d{4}-(0[1-9]|1[0-2])$")) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "period must match YYYY-MM");
        }

        try {
            YearMonth.parse(normalizedPeriod);
        } catch (DateTimeParseException ex) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "period must match YYYY-MM",
                    ex);
        }

        return normalizedPeriod;
    }
}
