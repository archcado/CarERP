package com.example.termproject.dto;

public record ForgotPasswordCodeRequest(
        String account,
        String email) {
}
