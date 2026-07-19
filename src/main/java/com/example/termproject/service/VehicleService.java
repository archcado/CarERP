package com.example.termproject.service;

import com.example.termproject.dto.*;
import com.example.termproject.entity.*;
import com.example.termproject.exception.DuplicateVinException;
import com.example.termproject.exception.InvalidVehicleStatusException;
import com.example.termproject.exception.VehicleDeletionConflictException;
import com.example.termproject.repo.ProcurementQueryRepository;
import com.example.termproject.exception.VehicleNotFoundException;
import com.example.termproject.repo.VehicleDependencyQueryRepository;
import com.example.termproject.repo.VehicleRepo;
import com.example.termproject.repo.VehicleDependencySummary;
import com.example.termproject.repo.VehicleMaintenanceRepo;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class VehicleService {

    private final VehicleRepo vehicleRepo;
    private final VehicleMaintenanceRepo maintenanceRepo;
    private final VehicleDependencyQueryRepository dependencyQueryRepository;
    private final ProcurementQueryRepository procurementQueryRepository;

    @PersistenceContext
    private EntityManager entityManager;

    /**
     * 1. 取得所有車輛清單
     */
    public List<VehicleListItemDTO> getAll() {
        return vehicleRepo.findAll().stream()
                .map(VehicleListItemDTO::from)
                .collect(Collectors.toList());
    }

    /**
     * 2. 取得「販售中」車輛清單 (狀態不為 SOLD)
     */
    public List<VehicleListItemDTO> getForSaleList() {
        return vehicleRepo.findAll().stream()
                .filter(v -> v.getCurrentStatus() != VehicleStatus.SOLD)
                .map(VehicleListItemDTO::from)
                .collect(Collectors.toList());
    }

    /**
     * 3. 取得「已成交」車輛清單 (狀態為 SOLD)
     */
    public List<VehicleListItemDTO> getSoldList() {
        return vehicleRepo.findAll().stream()
                .filter(v -> v.getCurrentStatus() == VehicleStatus.SOLD)
                .map(VehicleListItemDTO::from)
                .collect(Collectors.toList());
    }

    /**
     * 4. 依據特定狀態篩選車輛
     */
    public List<VehicleListItemDTO> getByStatus(VehicleStatus status) {
        return vehicleRepo.findAll().stream()
                .filter(v -> v.getCurrentStatus() == status)
                .map(VehicleListItemDTO::from)
                .collect(Collectors.toList());
    }

    /**
     * 5. 透過車輛編號 (vehicleId) 取得單一台車的詳細資料
     */
    public VehicleDetailDTO getByVehicleId(String vehicleId) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));
        return convertToDetailDTO(vehicle);
    }

    /**
     * 6. 新增車輛資料 (含圖片、整備明細關聯綁定)
     */
    @Transactional
    public VehicleDetailDTO create(VehicleCreateRequestDTO request) {
        if (vehicleRepo.existsByVin(request.getVin())) {
            throw new DuplicateVinException(request.getVin());
        }

        Vehicles vehicle = new Vehicles();

        // 1. 映射基本屬性
        vehicle.setBrand(request.getBrand());
        vehicle.setModelName(request.getModelName());
        vehicle.setManufactureYear(request.getManufactureYear());
        vehicle.setLicensePlate(request.getLicensePlate());
        vehicle.setMileage(request.getMileage());
        vehicle.setDisplacement(request.getDisplacement());
        vehicle.setColor(request.getColor());
        vehicle.setVin(request.getVin());
        vehicle.setSuggestedPrice(request.getSuggestedPrice());
        vehicle.setNote(request.getNote());
        vehicle.setCurrentStatus(parseVehicleStatus(request.getCurrentStatus()));

        // 2. 處理關聯圖片 (自動遞增 displayOrder 排序)
        if (request.getImageUrls() != null && !request.getImageUrls().isEmpty()) {
            for (int i = 0; i < request.getImageUrls().size(); i++) {
                VehicleImage image = new VehicleImage();
                image.setImageUrl(request.getImageUrls().get(i));
                image.setVehicle(vehicle); // 雙向關聯指回主表
                image.setIsMain(i == 0);
                image.setDisplayOrder(i + 1);
                vehicle.getImages().add(image);
            }
        }

        // 3. 儲存至資料庫並立即 flush，讓 DB 端計算出 computed PK (vehicleId)
        Vehicles savedVehicle = vehicleRepo.saveAndFlush(vehicle);

        // 4. 重新從 DB 讀取最新狀態
        entityManager.refresh(savedVehicle);
        return convertToDetailDTO(savedVehicle);
    }

    /**
     * 7. 修改車輛資料 (含圖片關聯重整)
     */
    @Transactional
    public VehicleDetailDTO update(String vehicleId, VehicleUpdateRequestDTO request) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        // 1. 更新基本屬性
        if (request.getBrand() != null) {
            vehicle.setBrand(request.getBrand());
        }
        if (request.getModelName() != null) {
            vehicle.setModelName(request.getModelName());
        }
        if (request.getManufactureYear() != null) {
            vehicle.setManufactureYear(request.getManufactureYear());
        }
        if (request.getLicensePlate() != null) {
            vehicle.setLicensePlate(request.getLicensePlate());
        }
        if (request.getMileage() != null) {
            vehicle.setMileage(request.getMileage());
        }
        if (request.getDisplacement() != null) {
            vehicle.setDisplacement(request.getDisplacement());
        }
        if (request.getColor() != null) {
            vehicle.setColor(request.getColor());
        }
        if (request.getVin() != null) {
            if (!request.getVin().equals(vehicle.getVin()) && vehicleRepo.existsByVin(request.getVin())) {
                throw new DuplicateVinException(request.getVin());
            }
            vehicle.setVin(request.getVin());
        }
        vehicle.setSuggestedPrice(request.getSuggestedPrice() != null
                ? request.getSuggestedPrice()
                : vehicle.getSuggestedPrice());
        if (request.getNote() != null) {
            vehicle.setNote(request.getNote());
        }

        if (request.getCurrentStatus() != null) {
            vehicle.setCurrentStatus(parseVehicleStatus(request.getCurrentStatus()));
        }

        // 2. 更新關聯圖片 (採用覆蓋重整機制：清空舊相簿，重新綁定新相簿)
        if (request.getImageUrls() != null) {
            vehicle.getImages().clear(); // 清空舊關聯 (因 orphanRemoval = true 舊資料庫資料會被自動刪除)
            for (int i = 0; i < request.getImageUrls().size(); i++) {
                VehicleImage image = new VehicleImage();
                image.setImageUrl(request.getImageUrls().get(i));
                image.setVehicle(vehicle);
                image.setIsMain(i == 0);
                image.setDisplayOrder(i + 1);
                vehicle.getImages().add(image);
            }
        }

        // 3. 儲存並立即 flush 觸發資料庫 trigger (如 updated_at)
        Vehicles updatedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(updatedVehicle);
        return convertToDetailDTO(updatedVehicle);
    }

    /**
     * 8. 單獨修改車輛狀態
     */
    @Transactional
    public VehicleDetailDTO updateStatus(String vehicleId, VehicleStatusUpdateRequestDTO request) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        if (request.getCurrentStatus() != null) {
            vehicle.setCurrentStatus(parseVehicleStatus(request.getCurrentStatus()));
        }
        Vehicles updatedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(updatedVehicle);
        return convertToDetailDTO(updatedVehicle);
    }

    /**
     * 9. 刪除車輛資料
     */
    @Transactional
    public void delete(String vehicleId) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        VehicleDependencySummary dependencySummary = dependencyQueryRepository.findByVehicleId(vehicleId);
        if (dependencySummary.hasDependencies()) {
            throw VehicleDeletionConflictException.withDependencies(vehicleId, dependencySummary);
        }

        try {
            vehicleRepo.delete(vehicle);
            vehicleRepo.flush();
        } catch (DataIntegrityViolationException ex) {
            throw VehicleDeletionConflictException.fromConstraintGuard(vehicleId);
        }
    }

    // ── ⭐ 以下為擴充的「整備紀錄」獨立 CRUD 功能 ──

    /**
     * 取得單筆整備紀錄細節 (雙參數版本，與 Controller 保持一致)
     */

    public VehicleMaintenanceDTO getMaintenance(String vehicleId, String maintenanceId) {
        vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        // 先找出該保養紀錄
        VehicleMaintenance record = maintenanceRepo.findByMaintenanceId(maintenanceId)
                .orElseThrow(() -> new IllegalArgumentException("找不到該筆整備紀錄 ID: " + maintenanceId));

        // 驗證機制：確保這筆保養紀錄確實屬於該台車輛，防止 API 越權存取
        if (record.getVehicle() == null || !record.getVehicle().getVehicleId().equals(vehicleId)) {
            throw new IllegalArgumentException("此整備紀錄不屬於車籍編號為 " + vehicleId + " 的車輛！");
        }

        return convertToMaintenanceDTO(record);
    }

    /**
     * 2. 抽出重複的轉換邏輯 (Entity 轉 DTO)
     */
    private VehicleMaintenanceDTO convertToMaintenanceDTO(VehicleMaintenance m) {
        VehicleMaintenanceDTO dto = new VehicleMaintenanceDTO();
        dto.setMaintenanceId(m.getMaintenanceId());
        dto.setVendorName(m.getVendorName());
        dto.setItemDescription(m.getItemDescription());
        dto.setMaintenanceCost(m.getCost());
        dto.setStartDate(m.getStartDate());
        dto.setCompletionDate(m.getCompletionDate());
        dto.setMaintenanceStatus(m.getMaintenanceStatus());
        return dto;
    }

    /**
     * B. 為特定車輛「新增」整備紀錄
     */
    @Transactional
    public VehicleDetailDTO addMaintenance(String vehicleId, VehicleMaintenanceRequestDTO request) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        VehicleMaintenance newRecord = VehicleMaintenance.builder()
                .vehicle(vehicle)
                .vendorName(request.getVendorName())
                .itemDescription(request.getItemDescription())
                .cost(request.getCost())
                .startDate(request.getStartDate())
                .completionDate(request.getCompletionDate())
                .maintenanceStatus(request.getMaintenanceStatus())
                .build();

        // 藉由一對多雙向關聯機制將新紀錄加到集合中
        vehicle.getMaintenanceRecords().add(newRecord);

        Vehicles savedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(savedVehicle);
        return convertToDetailDTO(savedVehicle);
    }

    /**
     * C. 「修改」特定整備紀錄明細
     */
    @Transactional
    public VehicleDetailDTO updateMaintenance(String vehicleId, String maintenanceId, VehicleMaintenanceRequestDTO request) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        VehicleMaintenance record = maintenanceRepo.findByMaintenanceId(maintenanceId)
                .orElseThrow(() -> new IllegalArgumentException("找不到該筆整備紀錄 ID: " + maintenanceId));

        // 驗證欲修改的整備紀錄是否確實屬於該台車
        if (!record.getVehicle().getVehicleId().equals(vehicleId)) {
            throw new IllegalArgumentException("此整備紀錄不屬於該車輛，無法修改！");
        }

        // 修改內容
        record.setVendorName(request.getVendorName());
        record.setItemDescription(request.getItemDescription());
        record.setCost(request.getCost());
        record.setStartDate(request.getStartDate());
        record.setCompletionDate(request.getCompletionDate());
        record.setMaintenanceStatus(request.getMaintenanceStatus());

        Vehicles updatedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(updatedVehicle);
        return convertToDetailDTO(updatedVehicle);
    }

    /**
     * D. 「刪除」特定整備紀錄
     */
    @Transactional
    public VehicleDetailDTO deleteMaintenance(String vehicleId, String maintenanceId) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        VehicleMaintenance record = maintenanceRepo.findByMaintenanceId(maintenanceId)
                .orElseThrow(() -> new IllegalArgumentException("找不到該筆整備紀錄 ID: " + maintenanceId));

        if (!record.getVehicle().getVehicleId().equals(vehicleId)) {
            throw new IllegalArgumentException("此整備紀錄不屬於該車輛，無法進行刪除！");
        }

        // 利用 orphanRemoval機制，直接從集合中移除，JPA 即會自動在 DB 刪除該明細
        vehicle.getMaintenanceRecords().remove(record);

        Vehicles updatedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(updatedVehicle);
        return convertToDetailDTO(updatedVehicle);
    }


    // ── 內部私有輔助方法 ──

    private VehicleStatus parseVehicleStatus(String statusStr) {
        if (statusStr == null || statusStr.trim().isEmpty()) {
            return VehicleStatus.STOCK;
        }
        try {
            return VehicleStatus.valueOf(statusStr.toUpperCase().trim());
        } catch (IllegalArgumentException e) {
            throw new InvalidVehicleStatusException(statusStr);
        }
    }

    

    private VehicleDetailDTO convertToDetailDTO(Vehicles vehicle) {


    List<VehicleImageDTO> imageDTOs = new ArrayList<>();

    if (vehicle.getImages() != null) {

        imageDTOs = vehicle.getImages()
                .stream()
                .map(image -> VehicleImageDTO.builder()
                        .imageId(image.getImageId())
                        .imageUrl(image.getImageUrl())
                        .isMain(image.getIsMain())
                        .displayOrder(image.getDisplayOrder())
                        .build()
                )
                .collect(Collectors.toList());
    }


    String statusStr =
            vehicle.getCurrentStatus() != null
                    ? vehicle.getCurrentStatus().name()
                    : "STOCK";


    List<VehicleMaintenanceDTO> maintenanceDTOs =
            new ArrayList<>();


    if(vehicle.getMaintenanceRecords()!=null){

        maintenanceDTOs =
                vehicle.getMaintenanceRecords()
                .stream()
                .map(this::convertToMaintenanceDTO)
                .collect(Collectors.toList());
    }


    Integer suggestedPrice =
            vehicle.getSuggestedPrice();


    BigDecimal purchasePrice =
            procurementQueryRepository
            .findPurchasePriceByVehicleId(vehicle.getVehicleId())
            .orElse(null);



    return VehicleDetailDTO.builder()

            .vehicleId(vehicle.getVehicleId())
            .brand(vehicle.getBrand())
            .modelName(vehicle.getModelName())
            .manufactureYear(vehicle.getManufactureYear())
            .licensePlate(vehicle.getLicensePlate())
            .mileage(vehicle.getMileage())
            .displacement(vehicle.getDisplacement())
            .color(vehicle.getColor())
            .vin(vehicle.getVin())
            .note(vehicle.getNote())
            .price(suggestedPrice)
            .suggestedPrice(
                    suggestedPrice == null
                    ? null
                    : BigDecimal.valueOf(
                        suggestedPrice.longValue()
                    )
            )
            .currentStatus(statusStr)

            // ⭐ 修改這裡
            .images(imageDTOs)
            .maintenanceRecords(maintenanceDTOs)
            .purchasePrice(purchasePrice)
            .build();
}

}