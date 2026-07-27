package com.example.termproject.controller;

import com.example.termproject.dto.*;
import com.example.termproject.entity.VehicleStatus;
import com.example.termproject.service.VehicleService;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

@RestController
@RequestMapping("/api/vehicles")
@CrossOrigin(origins = "*") // 允許前端跨網域(CORS)呼叫 API
public class VehicleController {

    @Autowired
    private VehicleService vehicleService;

    /**
     * 1. 取得所有車輛清單
     * GET http://localhost:8080/api/vehicles
     */
    @GetMapping
    public ResponseEntity<List<VehicleListItemDTO>> getAllVehicles() {
        return ResponseEntity.ok(vehicleService.getAll());
    }

    /**
     * 2. 取得「販售中」車輛清單 (狀態不為 SOLD)
     * GET http://localhost:8080/api/vehicles/for-sale
     */
    @GetMapping("/for-sale")
    public ResponseEntity<List<VehicleListItemDTO>> getForSaleList() {
        return ResponseEntity.ok(vehicleService.getForSaleList());
    }

    /**
     * 3. 取得「已成交」車輛清單 (狀態為 SOLD)
     * GET http://localhost:8080/api/vehicles/sold
     */
    @GetMapping("/sold")
    public ResponseEntity<List<VehicleListItemDTO>> getSoldList() {
        return ResponseEntity.ok(vehicleService.getSoldList());
    }

    /**
     * 4. 依據特定狀態篩選車輛 (例如: /api/vehicles/status?status=STOCK)
     * GET http://localhost:8080/api/vehicles/status
     */
    @GetMapping("/status")
    public ResponseEntity<List<VehicleListItemDTO>> getByStatus(@RequestParam VehicleStatus status) {
        return ResponseEntity.ok(vehicleService.getByStatus(status));
    }

    /**
     * 5. 透過車輛編號 (vehicleId) 取得單一台車的詳細資料
     * GET http://localhost:8080/api/vehicles/VEH001
     */
    @GetMapping("/{vehicleId}")
    public ResponseEntity<VehicleDetailDTO> getByVehicleId(@PathVariable String vehicleId) {
        return ResponseEntity.ok(vehicleService.getByVehicleId(vehicleId));
    }

    /**
     * 6. 新增車輛資料 (含圖片上傳)
     * POST http://localhost:8080/api/vehicles
     */
    @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<VehicleDetailDTO> createVehicle(
            @Valid @RequestPart("vehicle") VehicleCreateRequestDTO request,
            @RequestPart(value = "image", required = false) MultipartFile image) {
        
        VehicleDetailDTO newVehicle = vehicleService.create(request, image);
        return ResponseEntity.status(HttpStatus.CREATED).body(newVehicle);
    }

    /**
     * 7. 修改車輛資料 (含圖片上傳)
     * PUT http://localhost:8080/api/vehicles/VEH001
     */
    @PutMapping(value = "/{vehicleId}", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<VehicleDetailDTO> updateVehicle(
            @PathVariable String vehicleId, 
            @Valid @RequestPart("vehicle") VehicleUpdateRequestDTO request,
            @RequestPart(value = "image", required = false) MultipartFile image) {
        
        VehicleDetailDTO updatedVehicle = vehicleService.update(vehicleId, request, image);
        return ResponseEntity.ok(updatedVehicle);
    }

    /**
     * 8. 單獨修改車輛狀態 (例如: 整備完成改 STOCK、交車改 SOLD)
     * PATCH http://localhost:8080/api/vehicles/VEH001/status
     */
    @PatchMapping("/{vehicleId}/status")
    public ResponseEntity<VehicleDetailDTO> updateStatus(
            @PathVariable String vehicleId, 
            @RequestBody VehicleStatusUpdateRequestDTO request) {
        VehicleDetailDTO updatedVehicle = vehicleService.updateStatus(vehicleId, request);
        return ResponseEntity.ok(updatedVehicle);
    }

    /**
     * 9. 刪除車輛資料
     * DELETE http://localhost:8080/api/vehicles/VEH001
     */
    @DeleteMapping("/{vehicleId}")
    public ResponseEntity<Void> deleteVehicle(@PathVariable String vehicleId) {
        vehicleService.delete(vehicleId);
        return ResponseEntity.noContent().build(); // 回傳 204 No Content 代表刪除成功
    }

    /**
     * 10. 依車牌查詢車輛簡易資訊及可用狀態
     * GET http://localhost:8080/api/vehicles/search-by-plate?plate=ABC-1234
     */
    @GetMapping("/search-by-plate")
    public ResponseEntity<VehiclePlateQueryDto> searchByPlate(@RequestParam("plate") String plate) {
        VehiclePlateQueryDto result = vehicleService.searchByPlate(plate);
        return ResponseEntity.ok(result);
    }

    // =========================================================================
    // 車輛照片獨立管理 API (對應 VehicleImage Entity)
    // =========================================================================

    /**
     * 11. 單獨上傳/批次新增車輛照片
     * POST http://localhost:8080/api/vehicles/VEH002/images
     */
    @PostMapping(value = "/{vehicleId}/images", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<VehicleDetailDTO> uploadVehicleImages(
            @PathVariable String vehicleId,
            @RequestPart("files") MultipartFile[] files) {

        VehicleDetailDTO updatedVehicle = vehicleService.uploadImages(vehicleId, files);
        return ResponseEntity.ok(updatedVehicle);
    }

    /**
     * 12. 刪除指定的車輛照片
     * DELETE http://localhost:8080/api/vehicles/VEH002/images/1
     */
    @DeleteMapping("/{vehicleId}/images/{imageId}")
    public ResponseEntity<VehicleDetailDTO> deleteVehicleImage(
            @PathVariable String vehicleId,
            @PathVariable Long imageId) {

        VehicleDetailDTO updatedVehicle = vehicleService.deleteImage(vehicleId, imageId);
        return ResponseEntity.ok(updatedVehicle);
    }

    // =========================================================================
    // 🌟 補上：車輛整備紀錄管理 API (對應 VehicleMaintenance Entity)
    // =========================================================================

    /**
     * 13. 新增整備紀錄
     * POST http://localhost:8080/api/vehicles/VEH002/maintenance
     */
    @PostMapping("/{vehicleId}/maintenance")
    public ResponseEntity<VehicleDetailDTO> addMaintenance(
            @PathVariable String vehicleId,
            @Valid @RequestBody VehicleMaintenanceRequestDTO request) {

        VehicleDetailDTO updatedVehicle = vehicleService.addMaintenance(vehicleId, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(updatedVehicle);
    }

    /**
     * 14. 修改整備紀錄
     * PUT http://localhost:8080/api/vehicles/VEH002/maintenance/MNT000000052
     */
    @PutMapping("/{vehicleId}/maintenance/{maintenanceId}")
    public ResponseEntity<VehicleDetailDTO> updateMaintenance(
            @PathVariable String vehicleId,
            @PathVariable String maintenanceId,
            @Valid @RequestBody VehicleMaintenanceRequestDTO request) {

        VehicleDetailDTO updatedVehicle = vehicleService.updateMaintenance(vehicleId, maintenanceId, request);
        return ResponseEntity.ok(updatedVehicle);
    }

    /**
     * 15. 刪除整備紀錄
     * DELETE http://localhost:8080/api/vehicles/VEH002/maintenance/MNT000000052
     */
    @DeleteMapping("/{vehicleId}/maintenance/{maintenanceId}")
    public ResponseEntity<VehicleDetailDTO> deleteMaintenance(
            @PathVariable String vehicleId,
            @PathVariable String maintenanceId) {

        VehicleDetailDTO updatedVehicle = vehicleService.deleteMaintenance(vehicleId, maintenanceId);
        return ResponseEntity.ok(updatedVehicle);
    }
}