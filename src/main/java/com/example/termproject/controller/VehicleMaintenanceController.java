package com.example.termproject.controller;

import com.example.termproject.dto.*;
import com.example.termproject.service.VehicleService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/vehicles")
@RequiredArgsConstructor
public class VehicleMaintenanceController {

    private final VehicleService vehicleService;

    // ── 補充：整備紀錄 (Maintenance) 獨立子端點 ──

    /**
     * 11. 取得單筆整備紀錄
     * GET http://localhost:8080/api/vehicles/VEH001/maintenances/MNT001
     */
    @GetMapping("/{vehicleId}/maintenances/{maintenanceId}")
    public ResponseEntity<VehicleMaintenanceDTO> getMaintenance(
            @PathVariable String vehicleId,
            @PathVariable String maintenanceId) {
        return ResponseEntity.ok(vehicleService.getMaintenance(vehicleId, maintenanceId));
    }

    /**
     * 12. 新增整備紀錄
     * POST http://localhost:8080/api/vehicles/VEH001/maintenances
     */
    @PostMapping("/{vehicleId}/maintenances")
    public ResponseEntity<VehicleDetailDTO> addMaintenance(
            @PathVariable String vehicleId,
            @Valid @RequestBody VehicleMaintenanceRequestDTO request) {
        VehicleDetailDTO updatedVehicle = vehicleService.addMaintenance(vehicleId, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(updatedVehicle);
    }

    /**
     * 13. 修改整備紀錄
     * PUT http://localhost:8080/api/vehicles/VEH001/maintenances/MNT001
     */
    @PutMapping("/{vehicleId}/maintenances/{maintenanceId}")
    public ResponseEntity<VehicleDetailDTO> updateMaintenance(
            @PathVariable String vehicleId,
            @PathVariable String maintenanceId,
            @Valid @RequestBody VehicleMaintenanceRequestDTO request) {
        VehicleDetailDTO updatedVehicle = vehicleService.updateMaintenance(vehicleId, maintenanceId, request);
        return ResponseEntity.ok(updatedVehicle);
    }

    /**
     * 14. 刪除整備紀錄
     * DELETE http://localhost:8080/api/vehicles/VEH001/maintenances/MNT001
     */
    @DeleteMapping("/{vehicleId}/maintenances/{maintenanceId}")
    public ResponseEntity<VehicleDetailDTO> deleteMaintenance(
            @PathVariable String vehicleId,
            @PathVariable String maintenanceId) {
        VehicleDetailDTO updatedVehicle = vehicleService.deleteMaintenance(vehicleId, maintenanceId);
        return ResponseEntity.ok(updatedVehicle);
    }
}