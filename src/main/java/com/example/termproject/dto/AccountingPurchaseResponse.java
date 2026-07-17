package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

public record AccountingPurchaseResponse(
        String accountingPurchaseId,
        String sourceType,
        String accountingStatus,
        LocalDate transactionDate,
        String procurementId,
        String maintenanceId,
        String vehicleId,
        String plate,
        String brand,
        String model,
        Short year,
        String color,
        String handledByEmployeeId,
        String handledByEmployeeName,
        String reviewedByEmployeeId,
        String reviewedByEmployeeName,
        LocalDate billingDate,
        LocalDate dueDate,
        BigDecimal payableAmount,
        BigDecimal totalPayments,
        BigDecimal totalPaymentReversals,
        BigDecimal netCashPaid,
        String paymentStatus,
        String note,
        LocalDateTime createdAt,
        LocalDateTime updatedAt) {
}

