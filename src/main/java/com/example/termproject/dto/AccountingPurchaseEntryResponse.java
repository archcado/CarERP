package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

public record AccountingPurchaseEntryResponse(
        String accountingPurchaseId,
        Long purchaseEntryId,
        String entryTypeCode,
        String entryTypeName,
        LocalDate entryDate,
        BigDecimal amount,
        String paymentMethodCode,
        String referenceNo,
        boolean voided,
        Long voidedByUserId,
        LocalDateTime voidedAt,
        String voidReason,
        String note,
        Long createdByUserId,
        LocalDateTime createdAt) {
}

