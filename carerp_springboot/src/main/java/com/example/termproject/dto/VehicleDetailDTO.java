package com.example.termproject.dto;

import com.example.termproject.entity.Vehicles;
import com.example.termproject.entity.VehicleStatus;
import java.time.LocalDateTime;
import lombok.Data;

/**
 * 給前端「車輛詳細資料」頁面用的 DTO（vehicle-management-detail.html）。
 */
@Data
public class VehicleDetailDTO {
    private Integer vehicleSeq;
    private String vehicleId;
    private String vin;
    private String licensePlate;
    private String brand;
    private String modelName;
    private Short manufactureYear;
    private String color;
    private Integer displacement;
    private Integer mileage;
    private VehicleStatus currentStatus;
    private String note;
    private Integer price;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;

    public static VehicleDetailDTO from(Vehicles v) {
        VehicleDetailDTO dto = new VehicleDetailDTO();
        dto.setVehicleSeq(v.getVehicleSeq());
        dto.setVehicleId(v.getVehicleId());
        dto.setVin(v.getVin());
        dto.setLicensePlate(v.getLicensePlate());
        dto.setBrand(v.getBrand());
        dto.setModelName(v.getModelName());
        dto.setManufactureYear(v.getManufactureYear());
        dto.setColor(v.getColor());
        dto.setDisplacement(v.getDisplacement());
        dto.setMileage(v.getMileage());
        dto.setCurrentStatus(v.getCurrentStatus());
        dto.setNote(v.getNote());
        dto.setCreatedAt(v.getCreatedAt());
        dto.setUpdatedAt(v.getUpdatedAt());
        dto.setPrice(v.getPrice());
        return dto;
    }
}