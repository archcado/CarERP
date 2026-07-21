package com.example.termproject.dto;

import java.math.BigDecimal;
import java.util.List;

import com.example.termproject.entity.VehicleCertificationStatus;
import com.example.termproject.entity.VehicleFuelType;
import com.fasterxml.jackson.annotation.JsonAlias;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;
/**
 * 對應「車籍資料」頁面的 新增(addModal) 表單。
 */

@Data
@NoArgsConstructor
@AllArgsConstructor
public class VehicleCreateRequestDTO {
    private String vehicleId;
    @NotBlank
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
    @NotNull
    @PositiveOrZero
    @JsonAlias("price")
    private Integer suggestedPrice;
    private BigDecimal purchasePrice;
    private String currentStatus;     // 採用 String，以利前後端 JSON 傳輸與 Service 防呆轉換
    private List<String> imageUrls;   // 前端傳入的車輛相簿網址清單
    private VehicleCertificationStatus certificationStatus;
    private VehicleFuelType fuelType;
}