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
<<<<<<< HEAD
=======

    // 'ONLINE' = 線上合約（PDF預覽頁）；其他值 = 實際上傳的檔案
    private String filePath;

    // 簽名圖片路徑；null = 尚未簽署
    // 兩者皆非 null 才算「已簽署」，否則為「待簽署」
    private String customerSign;
    private String saleSign;
>>>>>>> master
}
