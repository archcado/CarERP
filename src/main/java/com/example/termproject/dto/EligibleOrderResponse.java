package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 可由指定銷售商機綁定的既有訂單。
 */
public record EligibleOrderResponse(
        String orderId,
        String customerId,
        String salespersonId,
        String orderStatus,
        BigDecimal totalAmount,
        LocalDateTime createdAt) {
}
