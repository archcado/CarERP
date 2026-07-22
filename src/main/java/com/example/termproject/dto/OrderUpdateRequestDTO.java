package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

import com.example.termproject.entity.OrderStatus;

import lombok.Data;

@Data
public class OrderUpdateRequestDTO {
    private String customerId;
<<<<<<< HEAD
=======
    private String customerName;
>>>>>>> master
    private String vehicleId;
    private String paymentMethod;
    private LocalDate deliveryDate;
    private BigDecimal totalAmount;
    private BigDecimal depositAmount;
    private OrderStatus orderStatus;
    private String note;
}
