package com.example.termproject.dto;

import java.time.LocalDateTime;

public record SalespersonDetailResponse(
		String salespersonId,
		String employeeId,
		String employeeName,
		String employeeEmail,
		String employeePhone,
		String positionName,
		String employmentStatus,
		Integer maxActiveOpportunities,
		Boolean acceptingAssignments,
		String note,
		LocalDateTime createdAt,
		LocalDateTime updatedAt) {
}
