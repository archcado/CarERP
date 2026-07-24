package com.example.termproject.dto;

/**
 * 將既有訂單反向綁定至銷售商機。
 *
 * @param orderId 訂單編號
 * @param salespersonId 商機負責業務編號
 */
public record LinkOpportunityOrderRequest(
        String orderId,
        String salespersonId) {
}
