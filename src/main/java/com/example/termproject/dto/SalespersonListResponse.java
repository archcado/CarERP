package com.example.termproject.dto;

public record SalespersonListResponse(
		String salespersonId,
		String employeeId,
		String employeeName,
		String employeeEmail,
		String employeePhone,
		String positionName,
		String employmentStatus,
		Integer maxActiveOpportunities,
		Boolean acceptingAssignments,
		String note) {
}
