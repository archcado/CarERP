package com.example.termproject.entity;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import java.math.BigDecimal;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "vehicles")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Vehicles {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "vehicle_seq")
    private Integer vehicleSeq;

    @Column(name = "vehicle_id", insertable = false, updatable = false, length = 6)
    private String vehicleId;

    @Column(name = "vin", nullable = false, length = 17)
    private String vin;

    @Column(name = "license_plate", length = 15)
    private String licensePlate;

    @Column(name = "brand", nullable = false, length = 50)
    private String brand;

    @Column(name = "model_name", nullable = false, length = 50)
    private String modelName;

    @Column(name = "manufacture_year", nullable = false)
    private Short manufactureYear;

    @Column(name = "color", length = 20)
    private String color;

    @Column(name = "displacement")
    private Integer displacement;

    @Column(name = "mileage", nullable = false)
    private Integer mileage;

    @Enumerated(EnumType.STRING)
    @Column(name = "current_status", nullable = false, length = 30)
    private VehicleStatus currentStatus = VehicleStatus.STOCK;

    @Column(name = "note", length = 500)
    private String note;

    @Column(name = "suggested_price", nullable = false)
    private BigDecimal suggestedPrice;

    @Column(name = "purchase_price", precision = 12, scale = 0, nullable = false)
    private BigDecimal purchasePrice;

    @Column(name = "created_at", insertable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at", insertable = false, updatable = false)
    private LocalDateTime updatedAt;

    @Enumerated(EnumType.STRING)
    @Column(name = "fuel_type")
    private VehicleFuelType fuelType;

    @Enumerated(EnumType.STRING)
    @Column(name = "certification_status")
    private VehicleCertificationStatus certificationStatus;

    /**
     * 車輛圖片
     */
    @OneToMany(mappedBy = "vehicle", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<VehicleImage> images = new ArrayList<>();

    /**
     * 車輛整備紀錄
     *
     * 使用 vehicle_id 關聯
     */
    @OneToMany(mappedBy = "vehicle", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<VehicleMaintenance> maintenanceRecords = new ArrayList<>();

}