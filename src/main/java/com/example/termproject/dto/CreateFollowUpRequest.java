package com.example.termproject.dto;

import java.time.LocalDateTime;

/**
 * 建立客戶追蹤排程的請求資料。
 *
 * @param customerId 客戶編號
 * @param opportunityId 商機編號，可為 null
 * @param scheduledAt 預計追蹤時間
 * @param followUpType 聯絡方式代碼
 * @param purpose 追蹤目的
 * @param priority 優先級代碼
 * @param note 排程備註，可為 null
 */
public record CreateFollowUpRequest(
        String customerId,
        String opportunityId,
        LocalDateTime scheduledAt,
        String followUpType,
        String purpose,
        String priority,
        String note) {
}
