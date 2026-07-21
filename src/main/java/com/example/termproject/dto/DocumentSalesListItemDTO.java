package com.example.termproject.dto;

import java.time.LocalDateTime;

import lombok.Data;

@Data
public class DocumentSalesListItemDTO {

    // 前端Table會有的訂單資料
    private String orderId;
    private LocalDateTime createdAt;

    //前端Table會有的客戶資料
    private String customerName;

    //前端Table會有的業務資料
    private String employeeName;

    //其他會用到的資料
    private String documentId;
}
