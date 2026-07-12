package com.example.termproject.entity;

import java.time.LocalDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import lombok.Data;

@Entity
@Table(name = "salespersons")
@Data
public class Salesperson {

	@Id
	@Column(name = "salesperson_id", nullable = false, length = 6, updatable = false, insertable = false)
	private String salespersonId;

	@Column(name = "employee_id", nullable = false, length = 6, insertable = false, updatable = false)
	private String employeeId;

	@OneToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "employee_id", nullable = false, unique = true)
	private Employees employee;

	@Column(name = "max_active_opportunities")
	private Integer maxActiveOpportunities;

	@Column(name = "accepting_assignments", nullable = false)
	private Boolean acceptingAssignments;

	@Column(name = "note", length = 500)
	private String note;

	@Column(name = "created_at", nullable = false, insertable = false, updatable = false)
	private LocalDateTime createdAt;

	@Column(name = "updated_at", nullable = false, insertable = false, updatable = false)
	private LocalDateTime updatedAt;
}
