package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

import com.example.termproject.entity.OrderStatus;

import lombok.Data;

@Data

public class OrderDetailDTO {

    // 查看MODAL會有的訂單資料
    private String orderId;
    private LocalDateTime createdAt;
    private BigDecimal totalAmount;
    private BigDecimal depositAmount;
    private String paymentMethod;
    private LocalDate deliveryDate;
    private String note;
    private OrderStatus orderStatus;

    // 編輯時需要拿來重新送出的原始關聯 ID
    private String customerId;
    private String vehicleId;

    // 查看MODAL會有的客戶資料
    private String customerName;
    private String customerPhone;
    private String customerEmail;
<<<<<<< HEAD
=======
    private String customerNationalId;
>>>>>>> master

    // 查看MODAL會有的業務資料
    // 原本以為要跟 Entity 欄位名字一樣
    // 但它只是一個單純裝資料的欄位,不需要跟來源 Entity 的欄位名稱一模一樣!!
    private String employeeName;

<<<<<<< HEAD
    // 查看MODAL會有的車籍資料
=======
    // 查看車籍資料
>>>>>>> master
    private String licensePlate;
    private String modelName;
    private String color;
    private Short manufactureYear;
    private Integer mileage;
    private Integer displacement;
<<<<<<< HEAD
=======
    private String vin;
    private String brand;

    // 合約文件資訊
    private String documentId;
    private String customerSign;
    private String saleSign;
>>>>>>> master

}
