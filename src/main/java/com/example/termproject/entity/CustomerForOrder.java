package com.example.termproject.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "customers")
@Data
@NoArgsConstructor
@AllArgsConstructor

public class CustomerForOrder {

    // 這是 Order 模組專用、不是正式完整的 Customer

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "customer_seq")
    private Integer customerSeq;

    @Column(name = "customer_id", insertable = false, updatable = false, length = 6)
    private String customerId;

    @Column(name = "customer_name", nullable = false, length = 50)
    private String customerName;

    @Column(name = "customer_phone", nullable = false, length = 20)
    private String customerPhone;

    @Column(name = "customer_email", length = 100)
    private String customerEmail;

    @Column(name = "assigned_salesperson_id", length = 6)
    private String assignedSalespersonId;

    @Column(name = "customer_national_id", nullable = false, length = 10)
    private String customerNationalId;
} 
