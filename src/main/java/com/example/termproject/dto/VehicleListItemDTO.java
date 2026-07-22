package com.example.termproject.dto;

import java.math.BigDecimal;

import com.example.termproject.entity.VehicleCertificationStatus;
import com.example.termproject.entity.VehicleFuelType;
import com.example.termproject.entity.VehicleImage;
import com.example.termproject.entity.Vehicles;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class VehicleListItemDTO {

    private String vehicleId;

    private String brand;

    private String modelName;

    private Short manufactureYear;

    private String licensePlate;

    private VehicleCertificationStatus certificationStatus;
    private VehicleFuelType fuelType;

    // 1. 新增 mileage（里程數）提供前端使用
    private Integer mileage;

    private BigDecimal suggestedPrice;

    // private Integer price;

    // 採購價格由 procurements 提供，車輛清單 DTO 暫保留欄位但不從 vehicles 映射
    private BigDecimal purchasePrice;

    private String currentStatus;

    private String mainImageUrl;

    /**
     * 靜態工廠方法：將 Entity 轉為 DTO
     */
    public static VehicleListItemDTO from(Vehicles vehicle) {

        if (vehicle == null) {
            return null;
        }

        VehicleListItemDTO dto = new VehicleListItemDTO();

        dto.setVehicleId(vehicle.getVehicleId());
        dto.setBrand(vehicle.getBrand());
        dto.setModelName(vehicle.getModelName());
        dto.setManufactureYear(vehicle.getManufactureYear());
        dto.setLicensePlate(vehicle.getLicensePlate());
        dto.setMileage(vehicle.getMileage());
        dto.setSuggestedPrice(vehicle.getSuggestedPrice());
        dto.setPurchasePrice(vehicle.getPurchasePrice());

        dto.setCurrentStatus(
                vehicle.getCurrentStatus() != null
                        ? vehicle.getCurrentStatus().name()
                        : null);

        if (vehicle.getImages() != null && !vehicle.getImages().isEmpty()) {

            String mainImage = vehicle.getImages()
                    .stream()
                    .filter(img -> Boolean.TRUE.equals(img.getIsMain()))
                    .map(VehicleImage::getImageUrl)
                    .findFirst()
                    .orElse(vehicle.getImages().get(0).getImageUrl());

            dto.setMainImageUrl(mainImage);
        }

        return dto;
    }
}