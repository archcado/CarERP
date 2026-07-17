package com.example.termproject.controller;

import com.example.termproject.dto.*;
import com.example.termproject.service.VehicleService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/vehicles")
@RequiredArgsConstructor
public class VehicleMaintenanceController {

    private final VehicleService vehicleService;

    /**
     * 查看單筆整備紀錄細節
     * GET /api/vehicles/{vehicleId}/maintenances/{maintenanceId}
     */
    @GetMapping("/{vehicleId}/maintenances/{maintenanceId}")
    public ResponseEntity<VehicleMaintenanceDTO> getMaintenance(
            @PathVariable String vehicleId,
            @PathVariable String maintenanceId) {
        return ResponseEntity.ok(vehicleService.getMaintenance(vehicleId, maintenanceId));
    }

    /**
     * 新增整備紀錄
     * POST /api/vehicles/{vehicleId}/maintenances
     */
    @PostMapping("/{vehicleId}/maintenances")
    public ResponseEntity<VehicleDetailDTO> addMaintenance(
            @PathVariable String vehicleId,
            @RequestBody VehicleMaintenanceRequestDTO request) {
        return ResponseEntity.ok(vehicleService.addMaintenance(vehicleId, request));
    }

    /**
     * 修改整備紀錄
     * PUT /api/vehicles/{vehicleId}/maintenances/{maintenanceId}
     */
    @PutMapping("/{vehicleId}/maintenances/{maintenanceId}")
    public ResponseEntity<VehicleDetailDTO> updateMaintenance(
            @PathVariable String vehicleId,
            @PathVariable String maintenanceId,
            @RequestBody VehicleMaintenanceRequestDTO request) {
        return ResponseEntity.ok(vehicleService.updateMaintenance(vehicleId, maintenanceId, request));
    }

    /**
     * 刪除整備紀錄
     * DELETE /api/vehicles/{vehicleId}/maintenances/{maintenanceId}
     */
    @DeleteMapping("/{vehicleId}/maintenances/{maintenanceId}")
    public ResponseEntity<VehicleDetailDTO> deleteMaintenance(
            @PathVariable String vehicleId,
            @PathVariable String maintenanceId) {
        return ResponseEntity.ok(vehicleService.deleteMaintenance(vehicleId, maintenanceId));
    }
}