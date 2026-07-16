package com.example.termproject.entity;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "orders")
@Data
@NoArgsConstructor //無參數建構式
@AllArgsConstructor //全參數建構式

public class Orders {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "order_seq")
    private Integer orderSeq;

    @Column (name = "order_id", insertable = false, updatable = false, length = 6)
    private String orderId;

    @Column (name = "customer_id", nullable = false, length = 6)
    private String customerId;
    
    @Column (name = "vehicle_id", nullable = false, length = 6)
    private String vehicleId;

    @Column (name = "salesperson_id", nullable = false, length = 6)
    private String salespersonId;

    @Column (name = "deposit_amount", nullable = false, precision = 12, scale = 2) // 總共 12 位數，小數點後佔 2 位，DECIMAL (12, 2)
    private BigDecimal depositAmount = BigDecimal.ZERO; // 預設DEFAULT ((0.00))

    @Column (name = "total_amount", nullable = false, precision = 14, scale = 2)
    private BigDecimal totalAmount;
    
    @Column (name = "payment_method", nullable = false,length = 30)
    private String paymentMethod;

    @Enumerated(EnumType.STRING)
    @Column (name = "order_status", nullable = false, length = 20)
    private OrderStatus orderStatus = OrderStatus.PENDING; //做成enum，預設值是PENDING待處理

    @Column (name = "delivery_date")
    private LocalDate deliveryDate;

    @Column (name = "note", length = 500)
    private String note;

    @Column (name = "created_at", nullable = false, insertable = false, updatable = false)
    private LocalDateTime createdAt;
    
    @Column (name = "updated_at",nullable = false, insertable = false, updatable = false)
    private LocalDateTime updatedAt;
}