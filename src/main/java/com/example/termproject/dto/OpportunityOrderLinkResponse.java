package com.example.termproject.dto;

import java.time.LocalDateTime;

/**
 * 銷售商機與訂單的反向關聯，以及該訂單銷售合約的簽署狀態。
 */
public record OpportunityOrderLinkResponse(
        String opportunityId,
        String orderId,
        String orderStatus,
        String linkedByEmployeeId,
        LocalDateTime linkedAt,
        boolean customerSigned,
        boolean saleSigned,
        boolean fullySigned) {
}
