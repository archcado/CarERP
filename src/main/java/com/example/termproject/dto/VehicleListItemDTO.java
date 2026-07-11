package com.example.termproject.dto;

import com.example.termproject.entity.Vehicles;
import lombok.Data;

@Data // 如果有使用 Lombok
public class VehicleListItemDTO {
    private String vehicleId;
    private Short manufactureYear;
    private String licensePlate;
    private String brand;
    private String modelName;
    private Integer mileage;
    private String currentStatus;
    private Integer price; // ✨ 檢查：必須要有這個欄位！

    public static VehicleListItemDTO from(Vehicles vehicle) {
        VehicleListItemDTO dto = new VehicleListItemDTO();
        dto.setVehicleId(vehicle.getVehicleId());
        dto.setManufactureYear(vehicle.getManufactureYear());
        dto.setLicensePlate(vehicle.getLicensePlate());
        dto.setBrand(vehicle.getBrand());
        dto.setModelName(vehicle.getModelName());
        dto.setMileage(vehicle.getMileage());
        dto.setCurrentStatus(vehicle.getCurrentStatus().name());
        
        // ✨【核心關鍵】檢查有沒有漏掉這行！必須把實體的 price 塞給 DTO
        dto.setPrice(vehicle.getPrice()); 
        
        return dto;
    }
    
    // 如果你沒有在類別上方放 @Data，記得要在下方手動加上 getPrice() 和 setPrice() 方法喔！
}