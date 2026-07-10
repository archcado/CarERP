package com.example.termproject.dto;

import com.example.termproject.entity.VehicleStatus;
import lombok.Data;

/**
 * 單獨變更車輛狀態用（例如整備完成後從 PREPARING 改回 STOCK）。
 */


@Data
public class VehicleStatusUpdateRequestDTO {
    private VehicleStatus currentStatus;
}