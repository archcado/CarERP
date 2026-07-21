package com.example.termproject.dto;

import java.math.BigDecimal;
import java.util.List;

import com.example.termproject.entity.VehicleCertificationStatus;
import com.example.termproject.entity.VehicleFuelType;
import com.fasterxml.jackson.annotation.JsonAlias;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 對應「車籍資料」頁面的 編輯(formModal) 表單。
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class VehicleUpdateRequestDTO {
    private String vehicleId;
    @Size(max = 17)
    private String vin;
    private String licensePlate;
    private String brand;
    private String modelName;
    private Short manufactureYear;
    private String color;
    private Integer displacement;
    private Integer mileage;
    private String note;
    @PositiveOrZero
    @JsonAlias("price")
    private Integer suggestedPrice;
    private BigDecimal purchasePrice;
    private String currentStatus;     // 修改時傳入的新狀態
    private List<String> imageUrls;   // 修改後整套新相簿網址清單 (若不變可傳既有清單)
    private VehicleCertificationStatus certificationStatus;
    private VehicleFuelType fuelType;
    
}