package com.example.termproject.dto;

public record ChangePasswordRequest(
        String currentPassword,
        String newPassword
) {
}
