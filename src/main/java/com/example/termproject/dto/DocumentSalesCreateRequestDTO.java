package com.example.termproject.dto;

import lombok.Data;

@Data
public class DocumentSalesCreateRequestDTO {

    private String vehicleId;
    private String customerId;
    private String orderId;
    private String employeeId;
    private String docType;
    private String filePath;
    private String note;
}
