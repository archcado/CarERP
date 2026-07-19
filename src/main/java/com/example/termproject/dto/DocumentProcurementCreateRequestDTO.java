package com.example.termproject.dto;

import lombok.Data;

@Data
public class DocumentProcurementCreateRequestDTO {

    private String procurementId;
    private String vehicleId;
    private String employeeId;
    private String docType;
    private String filePath;
    private String note;
}
