package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

public record ProcurementResponse(
        String procurementId,
        String vehicleId,
        String licensePlate,
        String vin,
        String brand,
        String modelName,
        Short manufactureYear,
        String color,
        Integer displacement,
        Integer mileage,
        String currentStatus,
        LocalDate procurementDate,
        BigDecimal purchasePrice,
        String buyerEmployeeId,
        String buyerEmployeeName,
        String sellerType,
        String sellerName,
        String sellerIdNumber,
        String acquisitionSourceCode,
        boolean tradeIn,
        BigDecimal tradeInAmount,
        String procurementStatus,
        String approvedByEmployeeId,
        String approvedByEmployeeName,
        LocalDateTime approvedAt,
        LocalDateTime completedAt,
        String note,
        LocalDateTime createdAt,
        LocalDateTime updatedAt,
        BigDecimal totalMaintenanceCost,
        String orderId,
        String procurementAccountingId) {
}

