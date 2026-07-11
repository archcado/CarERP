package com.example.termproject.dto;

import java.time.LocalDate;

public record CreateSalespersonRequest(
        String employeeName,
        String nationalId,
        String employeePhone,
        String employeeEmail,
        LocalDate hireDate,
        LocalDate birthDate,
        String avatarUrl,
        String note,
        Integer maxActiveOpportunities,
        Boolean acceptingAssignments) {
}
