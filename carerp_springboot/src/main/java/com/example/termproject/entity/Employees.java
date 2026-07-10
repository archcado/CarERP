package com.example.termproject.entity;

import jakarta.persistence.*;
import lombok.Data;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "employees")
@Data
public class Employees {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "employee_seq")
    private Integer employeeSeq;

    @Column(name = "employee_id", insertable = false, updatable = false, length = 6)
    private String employeeId;

    @Column(name = "employee_name", nullable = false, length = 50)
    private String employeeName;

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

    @Column(name = "account", nullable = false, unique = true, length = 50)
    private String account;

    @Column(name = "password_hash", nullable = false, length = 255)
    private String passwordHash;

    @Column(name = "national_id", length = 10)
    private String nationalId;

    @Column(name = "hire_date")
    private LocalDate hireDate;

    @Column(name = "birth_date")
    private LocalDate birthDate;

    @Column(name = "avatar_url", length = 500)
    private String avatarUrl;

    @Column(name = "terminated_at")
    private LocalDateTime terminatedAt;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "position_id", nullable = false)
    private EmployeePosition position;

    @OneToOne(mappedBy = "employee", fetch = FetchType.LAZY)
    private Salesperson salesperson;

}
