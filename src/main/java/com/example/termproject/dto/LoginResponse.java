package com.example.termproject.dto;

public record LoginResponse(
        String token,
        String loginAccount,
        String employeeId,
        String employeeName,
        String email,
        String roleCode,
        String roleName
) {
}
