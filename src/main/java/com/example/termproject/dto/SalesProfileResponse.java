package com.example.termproject.dto;

public record SalesProfileResponse(
        String salespersonId,
        String employeeId,
        String employeeName,
        String employeePhone,
        String employeeEmail,
        String positionName,
        String employmentStatus,
        Integer maxActiveOpportunities,
        Boolean acceptingAssignments
) {
}
