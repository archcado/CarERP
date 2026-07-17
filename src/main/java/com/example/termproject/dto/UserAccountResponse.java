package com.example.termproject.dto;

import java.time.LocalDateTime;

public record UserAccountResponse(
        Long userId,
        String employeeCode,
        String username,
        String displayName,
        String email,
        String role,
        String roleName,
        boolean enabled,
        LocalDateTime lastLoginAt,
        LocalDateTime createdAt,
        String remark) {
}
