package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record AccountingSalesResponse(
        String accountingSalesId,
        String orderId,
        String sourceType,
        String accountingStatus,
        LocalDate transactionDate,
        String customerId,
        String customerName,
        String vehicleId,
        String plate,
        String brand,
        String model,
        Short year,
        String color,
        String salespersonId,
        String salespersonName,
        String handledByEmployeeId,
        String handledByEmployeeName,
        String reviewedByEmployeeId,
        String reviewedByEmployeeName,
        BigDecimal orderTotalAmount,
        String orderPaymentMethodCode,
        BigDecimal recognizedRevenue,
        BigDecimal totalCashReceipts,
        BigDecimal totalCashRefunds,
        BigDecimal netCashReceived,
        BigDecimal acquisitionCost,
        BigDecimal preparationCost,
        BigDecimal commissionAmount,
        BigDecimal grossProfit,
        BigDecimal grossMarginRate,
        BigDecimal contributionProfit,
        String paymentStatus,
        String note) {
}

