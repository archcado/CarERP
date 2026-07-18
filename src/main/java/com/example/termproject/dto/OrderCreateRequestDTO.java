package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

import com.example.termproject.entity.OrderStatus;

import lombok.Data;

@Data
public class OrderCreateRequestDTO {
    private String customerId;
    private String vehicleId;
    private String paymentMethod;
    private LocalDate deliveryDate;
    private BigDecimal depositAmount;
    private BigDecimal totalAmount;
    private OrderStatus orderStatus;
    private String note;
}
