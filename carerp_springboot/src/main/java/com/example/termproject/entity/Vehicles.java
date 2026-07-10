package com.example.termproject.entity;

import java.time.LocalDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;


/* 建立實體類別 Entity */

@Entity
@Table(name = "vehicles")
@NoArgsConstructor // 自動生成無參數建構式 (JPA 必要)
@AllArgsConstructor // 自動生成全參數建構式
@Data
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
    private Integer mileage = 0;


    @Enumerated(EnumType.STRING)
    @Column(name = "current_status", nullable = false, length = 30)
    private VehicleStatus currentStatus = VehicleStatus.STOCK;

    @Column(name = "note", length = 500)
    private String note;

    @Column(name = "price")
    private Integer price; // 或者用 BigDecimal price;

    @Column(name = "created_at", insertable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at", insertable = false, updatable = false)
    private LocalDateTime updatedAt;
}
