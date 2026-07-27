package com.example.termproject.dto;

public record ForgotPasswordRequest(
        String account,
        String email,
        String verificationCode,
        String newPassword) {
}
