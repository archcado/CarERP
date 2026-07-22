package com.example.termproject.dto;

public record SalespersonPerformanceResponse(
        String salespersonId,
        String employeeId,
        String employeeName,
        Boolean acceptingAssignments,
        int currentCustomerCount,
        int periodAssignedCustomerCount,
        int monthlyWonOpportunityCount,
        long monthlyWonOpportunityAmount) {
}
