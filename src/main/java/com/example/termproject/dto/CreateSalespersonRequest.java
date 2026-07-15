package com.example.termproject.dto;

public record CreateSalespersonRequest(
        String employeeName,
        String nationalId,
        String employeePhone,
        String employeeEmail,
        String note,
        Integer maxActiveOpportunities,
        Boolean acceptingAssignments) {
}
