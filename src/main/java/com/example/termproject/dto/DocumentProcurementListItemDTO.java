package com.example.termproject.dto;

import java.time.LocalDateTime;

import lombok.Data;

@Data
public class DocumentProcurementListItemDTO {

    // 前端Table會有的採購資料
    private String procurementId;
    private LocalDateTime createdAt;
    private String sellerName;
    private String employeeName;

    // 其他會用到的資料
    private String documentId;
<<<<<<< HEAD
;
=======

    // 簽名圖片路徑；null = 尚未簽署
    // 兩者皆非 null 才算「已簽署」，否則為「待簽署」
    private String customerSign;
    private String saleSign;
>>>>>>> master
}
