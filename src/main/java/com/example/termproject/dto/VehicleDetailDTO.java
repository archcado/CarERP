package com.example.termproject.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.util.List;

import com.example.termproject.entity.VehicleCertificationStatus;
import com.example.termproject.entity.VehicleFuelType;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class VehicleDetailDTO {

    private String vehicleId;

    private String brand;

    private String modelName;

    private Short manufactureYear;

    private String licensePlate;

    private Integer mileage;

    private Integer displacement;

    private String color;

    private String vin;

    private String note;


    /**
     * 相容舊前端欄位名稱，值與 suggestedPrice 同步。
     */
    private Integer price;


    /**
     * 車輛目前狀態
     */
    private String currentStatus;


    // 新增
    private List<VehicleImageDTO> images;


    /**
     * 整備紀錄
     */
    private List<VehicleMaintenanceDTO> maintenanceRecords;



    // ===============================
    // 新增 KPI 計算欄位
    // ===============================


    /**
     * 收車價格
     * 來源：procurements.purchase_price
     */
    private BigDecimal purchasePrice;



    /**
     * 整備總費用
     * 所有 maintenanceCost 加總
     */
    private BigDecimal maintenanceTotal;



    /**
     * 車輛建議售價（對應 vehicles.suggested_price）
     */
    private BigDecimal suggestedPrice;



    /**
     * 預估毛利
     *
     * 建議售價
     * - 收車價格
     * - 整備費用
     */
    private BigDecimal estimatedProfit;

    private VehicleCertificationStatus certificationStatus;
    private VehicleFuelType fuelType;
}