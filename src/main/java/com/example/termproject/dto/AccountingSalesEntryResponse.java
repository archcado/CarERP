package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

public record AccountingSalesEntryResponse(
        String accountingSalesId,
        String orderId,
        Long salesEntryId,
        LocalDate entryDate,
        String entryTypeCode,
        String entryTypeName,
        BigDecimal amount,
        String paymentMethodCode,
        String referenceNo,
        boolean voided,
        Long voidedByUserId,
        LocalDateTime voidedAt,
        String voidReason,
        Long createdByUserId,
        LocalDateTime createdAt,
        BigDecimal cashDelta,
        BigDecimal revenueDelta,
        BigDecimal runningNetCashReceived,
        BigDecimal runningRecognizedRevenue) {
}

