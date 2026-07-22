package com.example.termproject.service;

import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeParseException;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.DashboardSummaryResponse;
import com.example.termproject.dto.DashboardSummaryResponse.AccountingMetrics;
import com.example.termproject.dto.DashboardSummaryResponse.AdminMetrics;
import com.example.termproject.dto.DashboardSummaryResponse.OverviewMetrics;
import com.example.termproject.dto.DashboardSummaryResponse.VehicleMetrics;
import com.example.termproject.repo.DashboardRepository;
import com.example.termproject.repo.DashboardRepository.DashboardSummaryRow;

@Service
@Transactional(readOnly = true)
public class DashboardService {

    private final DashboardRepository dashboardRepository;

    public DashboardService(DashboardRepository dashboardRepository) {
        this.dashboardRepository = dashboardRepository;
    }

<<<<<<< HEAD
    public DashboardSummaryResponse getSummary(String requestedPeriod) {
=======
    public DashboardSummaryResponse getSummary(
            String requestedPeriod,
            String roleCode) {
>>>>>>> master
        YearMonth period = parsePeriod(requestedPeriod);
        DashboardSummaryRow row = dashboardRepository.findSummary(
                period.atDay(1),
                period.plusMonths(1).atDay(1));

<<<<<<< HEAD
=======
        boolean isAdmin = "ADMIN".equalsIgnoreCase(roleCode);
        boolean isAccounting = "ACCOUNTING".equalsIgnoreCase(roleCode);

>>>>>>> master
        return new DashboardSummaryResponse(
                period.toString(),
                LocalDateTime.now(),
                new OverviewMetrics(
                        row.unassignedCustomers(),
                        row.completedOrders(),
                        row.openOpportunities()),
<<<<<<< HEAD
                new AdminMetrics(
                        row.monthlyProcurementAmount(),
                        row.monthlyRecognizedRevenue(),
                        row.monthlyGrossProfit()),
                new AccountingMetrics(
                        row.monthlyReceipts(),
                        row.monthlyExpenses(),
                        row.outstandingReceivables()),
                new VehicleMetrics(row.preparingVehicles(), row.vehicleLastUpdatedAt()));
=======
                isAdmin
                        ? new AdminMetrics(
                                row.monthlyProcurementAmount(),
                                row.monthlyRecognizedRevenue(),
                                row.monthlyGrossProfit())
                        : null,
                isAdmin || isAccounting
                        ? new AccountingMetrics(
                                row.monthlyReceipts(),
                                row.monthlyExpenses(),
                                row.outstandingReceivables())
                        : null,
                new VehicleMetrics(
                        row.stockVehicles(),
                        row.soldVehicles(),
                        row.preparingVehicles(),
                        row.vehicleLastUpdatedAt()));
>>>>>>> master
    }

    private YearMonth parsePeriod(String requestedPeriod) {
        if (requestedPeriod == null || requestedPeriod.isBlank()) {
            return YearMonth.now();
        }

        try {
            return YearMonth.parse(requestedPeriod.trim());
        } catch (DateTimeParseException exception) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "period must match YYYY-MM",
                    exception);
        }
    }
}
