package com.example.termproject.dto;

public record AvailableEmployeeResponse(
        String employeeCode,
        String displayName,
        String email,
        String remark) {
}
