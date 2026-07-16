package com.example.termproject.dto;

public record AuthPrincipal(
        String loginAccount,
        String employeeId,
        String roleCode
) {
}