package com.example.termproject.dto;

import lombok.Data;
import java.math.BigDecimal;
import java.time.LocalDate;

@Data
public class VehicleMaintenanceRequestDTO {
    private String vendorName;
    private String itemDescription;
    private BigDecimal cost;
    private LocalDate startDate;
    private LocalDate completionDate;
    private String maintenanceStatus; // 例如: "UNDER_MAINTENANCE" 或 "COMPLETED"
}