package com.example.termproject.entity;

import jakarta.persistence.*;
import lombok.Data;
import java.math.BigDecimal;
import java.time.LocalDate;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

@Entity
@Table(name = "orders")
@Data
public class Order {
    @Id
    private String orderId;

    // 將原本的 ID 字串，改為對應的 Entity 物件
    // @ManyToOne
    // @JoinColumn(name = "customer_id", referencedColumnName = "customer_id", insertable = false, updatable = false)
    // private Customer customer;

    @ManyToOne
    @JoinColumn(name = "vehicle_id", referencedColumnName = "vehicle_id", insertable = false, updatable = false)
    private Vehicles vehicle;

    @ManyToOne
    @JoinColumn(name = "salesperson_id", referencedColumnName = "salesperson_id", insertable = false, updatable = false)
    private Salesperson salesperson;

    // 在 Order.java 實體類別中加入這段
    @OneToOne(mappedBy = "order") // 一個訂單對應一個合約文件
    @JsonIgnoreProperties("order") // 加上這行，確保 JSON 轉換時跳過 order 屬性
    private Document document;

    // 依然保留原始的 ID 欄位，方便存取
    private String customerId;
    private String vehicleId;
    private String salespersonId;

    private BigDecimal dealPrice;
    private BigDecimal depositAmount;
    private String paymentMethod;
    private String orderStatus;
    private LocalDate orderDate;
    private LocalDate deliveryDate;
    private String note;
}