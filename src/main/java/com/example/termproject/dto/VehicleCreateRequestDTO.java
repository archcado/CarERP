package com.example.termproject.dto;

import java.math.BigDecimal;
import java.util.List;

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
    private String vin;
    private String licensePlate;
    private String brand;
    private String modelName;
    private Short manufactureYear;
    private String color;
    private Integer displacement;
    private Integer mileage;
    private String note;
    private Integer price;
    private BigDecimal purchasePrice;
    private String currentStatus;     // 採用 String，以利前後端 JSON 傳輸與 Service 防呆轉換
    private List<String> imageUrls;   // 前端傳入的車輛相簿網址清單
}