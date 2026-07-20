package com.example.termproject.dto;

import java.util.List;

/**
 * 保留既有 customer-follow-ups.json 的外層資料結構。
 */
public record FollowUpListResponse(
        List<FollowUpResponse> customerFollowUps,
        String from,
        String to,
        String status,
        long totalElements) {

    public FollowUpListResponse(List<FollowUpResponse> customerFollowUps) {
        this(customerFollowUps, null, null, null, customerFollowUps.size());
    }
}
