package com.example.termproject.dto;

import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDate;

import com.example.termproject.entity.VehicleCertificationStatus;
import com.example.termproject.entity.VehicleFuelType;

@Data
public class VehicleMaintenanceDTO {
    private String maintenanceId;
    private String vendorName;
    private String itemDescription;
    private BigDecimal maintenanceCost;
    private LocalDate startDate;
    private LocalDate completionDate;
    private String maintenanceStatus;
    private VehicleCertificationStatus certificationStatus;
    private VehicleFuelType fuelType;
}