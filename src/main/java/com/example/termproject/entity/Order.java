package com.example.termproject.entity;

import jakarta.persistence.*;
import lombok.Data;
import org.hibernate.annotations.Generated; // ✨ 1. 加入此 import
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "orders")
@Data
public class Order {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "order_seq")
    private Integer orderSeq;

    // ✨ 2. 在計算欄位上加上 @Generated
    @Generated 
    @Column(name = "order_id", insertable = false, updatable = false)
    private String orderId;

    @Column(name = "customer_id", nullable = false, length = 6)
    private String customerId;

    @Column(name = "vehicle_id", nullable = false, length = 6)
    private String vehicleId;

    @Column(name = "salesperson_id", nullable = false, length = 6)
    private String salespersonId;

    @Column(name = "deposit_amount", nullable = false)
    private BigDecimal depositAmount;

    @Column(name = "payment_method", nullable = false, length = 30)
    private String paymentMethod;

    @Column(name = "order_status", nullable = false, length = 20)
    private String orderStatus = "PENDING";

    @Column(name = "delivery_date")
    private LocalDate deliveryDate;

    @Column(name = "note", length = 500)
    private String note;

    // ✨ 3. 在預設時間欄位上也加上 @Generated
    @Generated
    @Column(name = "created_at", insertable = false, updatable = false)
    private LocalDateTime createdAt;

    @Generated
    @Column(name = "updated_at", insertable = false, updatable = false)
    private LocalDateTime updatedAt;
}