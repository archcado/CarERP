package com.example.termproject.dto;

import lombok.Data;
/**
 * 對應「車籍資料」頁面的 新增(addModal) 表單。
 */

@Data
public class VehicleCreateRequestDTO {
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
}