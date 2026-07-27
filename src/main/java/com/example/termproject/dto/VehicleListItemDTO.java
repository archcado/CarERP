package com.example.termproject.dto;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Objects;

import com.example.termproject.entity.VehicleCertificationStatus;
import com.example.termproject.entity.VehicleFuelType;
import com.example.termproject.entity.VehicleImage;
import com.example.termproject.entity.VehicleMaintenance;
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

    // 里程數
    private Integer mileage;

    // 即時計算後的建議售價
    private BigDecimal suggestedPrice;

    // 進貨價格
    private BigDecimal purchasePrice;

    private String currentStatus;

    private String mainImageUrl;

    /**
     * 靜態工廠方法：將 Vehicles Entity 轉為 VehicleListItemDTO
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
        dto.setPurchasePrice(vehicle.getPurchasePrice());

        // -------------------------------------------------------------------
        // 🌟 核心計算邏輯：動態計算建議售價 (進貨價 * 1.15 + 整備總成本)
        // -------------------------------------------------------------------
        BigDecimal purchase = vehicle.getPurchasePrice() != null ? vehicle.getPurchasePrice() : BigDecimal.ZERO;

        // 累加非 CANCELLED (已取消) 狀態的整備金額
        BigDecimal maintenanceTotal = BigDecimal.ZERO;
        if (vehicle.getMaintenanceRecords() != null && !vehicle.getMaintenanceRecords().isEmpty()) {
            maintenanceTotal = vehicle.getMaintenanceRecords().stream()
                    // 排除狀態為 CANCELLED 的紀錄
                    .filter(r -> r.getMaintenanceStatus() == null || !"CANCELLED".equalsIgnoreCase(r.getMaintenanceStatus()))
                    // 🎯 注意：使用你的 Entity 欄位 getCost() 取得金額
                    .map(VehicleMaintenance::getCost)
                    .filter(Objects::nonNull)
                    .reduce(BigDecimal.ZERO, BigDecimal::add);
        }

        // 建議售價公式 = (進貨價 * 1.15) + 整備總成本 (四捨五入至整數)
        BigDecimal calculatedSuggestedPrice = purchase.multiply(new BigDecimal("1.15"))
                .add(maintenanceTotal)
                .setScale(0, RoundingMode.HALF_UP);

        // 如果計算出的金額大於 0 則採用計算值，否則退回使用 Entity 原本的 suggestedPrice
        if (calculatedSuggestedPrice.compareTo(BigDecimal.ZERO) > 0) {
            dto.setSuggestedPrice(calculatedSuggestedPrice);
        } else {
            dto.setSuggestedPrice(vehicle.getSuggestedPrice());
        }
        // -------------------------------------------------------------------

        // 設定車輛狀態
        dto.setCurrentStatus(
                vehicle.getCurrentStatus() != null
                        ? vehicle.getCurrentStatus().name()
                        : null);

        // 處理主圖圖片網址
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