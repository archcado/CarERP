package com.example.termproject.dto;

public record VerifyForgotPasswordCodeRequest(
        String account,
        String email,
        String verificationCode) {
}
