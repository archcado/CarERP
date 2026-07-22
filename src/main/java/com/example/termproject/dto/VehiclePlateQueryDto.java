package com.example.termproject.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class VehiclePlateQueryDto {

    private String vehicleId;
    private String brand;
    private String modelName;
    private String color;
    private Short manufactureYear;
    private String licensePlate;
    
    // 是否可用
    private Boolean available;
    
    // 若不可用，說明原因
    private String unavailableReason;
}