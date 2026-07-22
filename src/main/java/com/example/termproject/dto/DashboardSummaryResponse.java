package com.example.termproject.dto;

import java.time.LocalDateTime;

public record DashboardSummaryResponse(
        String period,
        LocalDateTime generatedAt,
        OverviewMetrics overview,
        AdminMetrics admin,
        AccountingMetrics accounting,
        VehicleMetrics vehicles
) {
    public record OverviewMetrics(
            long unassignedCustomers,
            long completedOrders,
            long openOpportunities
    ) {}

    public record AdminMetrics(
            long monthlyProcurementAmount,
            long monthlyRecognizedRevenue,
            long monthlyGrossProfit
    ) {}

    public record AccountingMetrics(
            long monthlyReceipts,
            long monthlyExpenses,
            long outstandingReceivables
    ) {}

    public record VehicleMetrics(
            long stockVehicles,
            long soldVehicles,
            long preparingVehicles,
            LocalDateTime lastUpdatedAt
    ) {}
}
