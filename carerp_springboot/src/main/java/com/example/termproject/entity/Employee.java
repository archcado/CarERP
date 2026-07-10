package com.example.termproject.entity;

import java.time.LocalDate;
import java.time.LocalDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "employees")
@Getter
@Setter
@NoArgsConstructor
public class Employee {

	@Id
	@Column(name = "employee_id", nullable = false, length = 6, updatable = false, insertable = false)
	private String employeeId;

	@Column(name = "employee_name", nullable = false, length = 50)
	private String employeeName;

	@Column(name = "national_id", length = 10)
	private String nationalId;

	@Column(name = "employee_phone", length = 20)
	private String employeePhone;

	@Column(name = "employee_email", length = 100)
	private String employeeEmail;

	@Column(name = "position_id", nullable = false)
	private Short positionId;

	@Column(name = "employment_status", nullable = false, length = 20)
	private String employmentStatus;

	@Column(name = "hire_date")
	private LocalDate hireDate;

	@Column(name = "birth_date")
	private LocalDate birthDate;

	@Column(name = "avatar_url", length = 500)
	private String avatarUrl;

	@Column(name = "terminated_at")
	private LocalDateTime terminatedAt;

	@Column(name = "note", length = 500)
	private String note;

	@Column(name = "created_at", nullable = false)
	private LocalDateTime createdAt;

	@Column(name = "updated_at", nullable = false)
	private LocalDateTime updatedAt;

	@OneToOne(mappedBy = "employee", fetch = FetchType.LAZY)
	private Salesperson salesperson;
}
