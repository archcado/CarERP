package com.example.termproject.dto;

public record SalespersonListResponse(
		String salespersonId,
		String employeeId,
		String employeeName,
		String employmentStatus,
		String employeePhone,
		String employeeEmail,
		Integer maxActiveOpportunities,
		Boolean acceptingAssignments) {
}
