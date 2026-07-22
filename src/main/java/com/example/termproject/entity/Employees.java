package com.example.termproject.entity;

import java.time.LocalDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "employees")
@Getter
@Setter
@NoArgsConstructor
public class Employees {

	/*
	 * SQL Server IDENTITY 流水號。 它不是資料庫主鍵，所以不能標 @Id。
	 */
	@Column(name = "employee_seq", insertable = false, updatable = false)
	private Integer employeeSeq;

	/*
	 * 資料庫真正主鍵。 由 SQL Server 根據 employee_seq 計算： EMP001、EMP002……
	 */
	@Id
	@Column(name = "employee_id", length = 6, insertable = false, updatable = false)
	private String employeeId;

	@Column(name = "employee_name", nullable = false, length = 50)
	private String employeeName;

	@Column(name = "national_id", nullable = false, length = 10)
	private String nationalId;

	@Column(name = "employee_phone", length = 20)
	private String employeePhone;

	@Column(name = "employee_email", length = 100)
	private String employeeEmail;

	@Column(name = "employment_status", nullable = false, length = 20)
	private String employmentStatus = "ACTIVE";

	@Column(name = "note", length = 500)
	private String note;

	@Column(name = "created_at", insertable = false, updatable = false)
	private LocalDateTime createdAt;

	@Column(name = "updated_at", insertable = false)
	private LocalDateTime updatedAt;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "position_id", nullable = false)
	private EmployeePosition position;
}
