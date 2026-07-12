package com.example.termproject.dto;

import java.time.LocalDateTime;

/**
 * 修改或重新安排追蹤排程。
 *
 * <p>客戶與商機歸屬不允許透過此 API 變更。</p>
 */
public record UpdateFollowUpRequest(
        LocalDateTime scheduledAt,
        String followUpType,
        String purpose,
        String priority,
        String note) {
}
