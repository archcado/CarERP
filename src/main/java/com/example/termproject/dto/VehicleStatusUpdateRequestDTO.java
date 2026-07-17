package com.example.termproject.dto;

import com.example.termproject.entity.VehicleStatus;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 單獨變更車輛狀態用（例如整備完成後從 PREPARING 改回 STOCK）。
 */


@Data
@NoArgsConstructor
@AllArgsConstructor
public class VehicleStatusUpdateRequestDTO {
    private String currentStatus; // 前端欲單獨修改成的狀態值，例如："SOLD" 或 "PREPARING"
}