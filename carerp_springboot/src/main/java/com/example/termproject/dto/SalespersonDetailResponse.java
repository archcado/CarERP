package com.example.termproject.dto;

import java.time.LocalDate;
import java.time.LocalDateTime;

public record SalespersonDetailResponse(
		String salespersonId,
		String employeeId,
		String employeeName,
		String employmentStatus,
		String employeePhone,
		String employeeEmail,
		Short positionId,
		LocalDate hireDate,
		LocalDate birthDate,
		String avatarUrl,
		String note,
		Integer maxActiveOpportunities,
		Boolean acceptingAssignments,
		LocalDateTime createdAt,
		LocalDateTime updatedAt) {
}
