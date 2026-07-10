package com.example.termproject.entity;

import jakarta.persistence.*;
import lombok.Data;

@Entity
@Table(name = "employee_positions")
@Data
public class EmployeePosition {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "position_id")
    private Byte positionId;

    @Column(name = "position_name", nullable = false, length = 50)
    private String positionName;

    @Column(name = "description", length = 200)
    private String description;

}