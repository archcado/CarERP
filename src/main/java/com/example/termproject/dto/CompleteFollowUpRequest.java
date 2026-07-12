package com.example.termproject.dto;

/**
 * 完成追蹤時所需的聯絡結果。
 */
public record CompleteFollowUpRequest(
        String result,
        String completionSummary,
        String note) {
}
