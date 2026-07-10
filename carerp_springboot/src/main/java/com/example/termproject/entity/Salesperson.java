package com.example.termproject.entity;

import java.time.LocalDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "salespersons")
@Getter
@Setter
@NoArgsConstructor
public class Salesperson {

	@Id
	@Column(name = "salesperson_id", nullable = false, length = 6, updatable = false, insertable = false)
	private String salespersonId;

	@OneToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "employee_id", nullable = false, unique = true)
	private Employee employee;

	@Column(name = "max_active_opportunities")
	private Integer maxActiveOpportunities;

	@Column(name = "accepting_assignments", nullable = false)
	private Boolean acceptingAssignments;

	@Column(name = "note", length = 500)
	private String note;

	@Column(name = "created_at", nullable = false)
	private LocalDateTime createdAt;

	@Column(name = "updated_at", nullable = false)
	private LocalDateTime updatedAt;
}
