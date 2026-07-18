package com.example.termproject.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "employee_positions")
@Getter
@Setter
@NoArgsConstructor
public class EmployeePosition {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "position_id")
    private Byte positionId;

    @Column(
        name = "position_name",
        nullable = false,
        unique = true,
        length = 50
    )
    private String positionName;

    @Column(name = "description", length = 200)
    private String description;
}