package com.example.termproject.dto;

import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDate;

@Data
public class VehicleMaintenanceDTO {
    private String maintenanceId;
    private String vendorName;
    private String itemDescription;
    private BigDecimal maintenanceCost;
    private LocalDate startDate;
    private LocalDate completionDate;
    private String maintenanceStatus;
}