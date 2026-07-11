package com.example.termproject.dto;

import java.time.LocalDate;
import java.time.LocalDateTime;

public record SalespersonDetailResponse(
		String salespersonId,
		String employeeId,
		String employeeName,
		String employeeEmail,
		String employeePhone,
		String positionCode,
		String positionName,
		String employmentStatus,
		Integer maxActiveOpportunities,
		Boolean acceptingAssignments,
		LocalDate hireDate,
		LocalDate birthDate,
		String avatarUrl,
		LocalDateTime terminatedAt,
		String note,
		LocalDateTime createdAt,
		LocalDateTime updatedAt) {
}
