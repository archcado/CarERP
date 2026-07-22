package com.example.termproject.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import com.example.termproject.entity.OrderStatus;

import lombok.Data;

@Data
public class OrderListItemDTO {

    //前端Table會有的訂單資料
    private String orderId;
    private LocalDateTime createdAt;
    private BigDecimal totalAmount;
    private OrderStatus orderStatus;


    //前端Table會有的業務資料
    private String employeeName;

    //前端Table會有的客戶資料
    private String customerName;

    //前端Table會有的車籍資料
    private String licensePlate;

    //前端Table會有的合約資料
    private String documentId;
<<<<<<< HEAD
=======
    // 'ONLINE' = 線上合約；其他值 = 已上傳的實際檔案路徑
    private String filePath;
>>>>>>> master

}
