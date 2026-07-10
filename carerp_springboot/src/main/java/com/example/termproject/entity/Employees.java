package com.example.termproject.entity;

<<<<<<< HEAD
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Data;

@Entity
@Table(name = "employee")
@Data
public class Employees {
	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "user_id")
	private Integer id;

	@Column(name = "account", nullable = false, unique = true, length = 50)
	private String account;

	@Column(name = "password_hash")
	private String password;
	
	public String getPassword() {
	    return password;
	}

	@Column(name = "employee_name")
	private String employeeName;

	@Column(name = "employee_no")
	private String employeeNo;

	@Column(name = "position")
	private String position;
}
=======
import jakarta.persistence.*;
import lombok.Data;

import java.time.LocalDateTime;

@Entity
@Table(name = "employees")
@Data
public class Employees {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "employee_seq")
    private Integer employeeSeq;

    // SQL Server 計算欄位：EMP001、EMP002
    // 不讓 JPA 新增或修改
    @Column(name = "employee_id", insertable = false, updatable = false, length = 6)
    private String employeeId;

    @Column(name = "employee_name", nullable = false, length = 50)
    private String employeeName;

    @Column(name = "employee_phone", length = 20)
    private String employeePhone;

    @Column(name = "employee_email", length = 100)
    private String employeeEmail;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "position_id", nullable = false)
    private EmployeePosition position;

    @Column(name = "employment_status", nullable = false, length = 20)
    private String employmentStatus = "ACTIVE";

    @Column(name = "note", length = 500)
    private String note;

    @Column(name = "created_at", insertable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at", insertable = false)
    private LocalDateTime updatedAt;

    @Column(name = "account", nullable = false, unique = true, length = 50)
    private String account;

    @Column(name = "password_hash", nullable = false, length = 255)
    private String passwordHash;
   
}
>>>>>>> login
