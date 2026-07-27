package com.example.termproject.service;

import com.example.termproject.dto.*;
import com.example.termproject.entity.*;
import com.example.termproject.exception.DuplicateVinException;
import com.example.termproject.exception.InvalidVehicleStatusException;
import com.example.termproject.exception.VehicleDeletionConflictException;
import com.example.termproject.exception.VehicleNotFoundException;
import com.example.termproject.repo.OrderRepository;
import com.example.termproject.repo.VehicleDependencyQueryRepository;
import com.example.termproject.repo.VehicleDependencySummary;
import com.example.termproject.repo.VehicleImageRepo;
import com.example.termproject.repo.VehicleMaintenanceRepo;
import com.example.termproject.repo.VehicleRepo;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.File;
import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class VehicleService {

    private final VehicleRepo vehicleRepo;
    private final VehicleMaintenanceRepo maintenanceRepo;
    private final VehicleDependencyQueryRepository dependencyQueryRepository;
    private final OrderRepository orderRepository;
    private final VehicleImageRepo imageRepo; // 注入 VehicleImageRepo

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
     * 6. 新增車輛資料 (支援圖片檔案上傳)
     */
    @Transactional
    public VehicleDetailDTO create(VehicleCreateRequestDTO request, MultipartFile image) {
        if (request.getVin() != null && !request.getVin().trim().isEmpty()) {
            if (vehicleRepo.existsByVin(request.getVin().trim())) {
                throw new DuplicateVinException(request.getVin().trim());
            }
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
        vehicle.setVin(request.getVin() != null ? request.getVin().trim() : null);
        vehicle.setPurchasePrice(request.getPurchasePrice());
        vehicle.setNote(request.getNote());
        vehicle.setCurrentStatus(parseVehicleStatus(request.getCurrentStatus()));
        vehicle.setCertificationStatus(request.getCertificationStatus());
        vehicle.setFuelType(request.getFuelType());

        // 強制由後端計算建議售價
        refreshSuggestedPrice(vehicle);

        // 先儲存取得 vehicleId
        Vehicles savedVehicle = vehicleRepo.saveAndFlush(vehicle);

        // 2. 處理圖片上傳
        if (image != null && !image.isEmpty()) {
            String imageUrl = saveUploadedFile(image, savedVehicle.getVehicleId());

            if (savedVehicle.getImages() == null) {
                savedVehicle.setImages(new ArrayList<>());
            }

            VehicleImage imgEntity = new VehicleImage();
            imgEntity.setImageUrl(imageUrl);
            imgEntity.setVehicle(savedVehicle);
            imgEntity.setIsMain(true);
            imgEntity.setDisplayOrder(1);
            savedVehicle.getImages().add(imgEntity);

            savedVehicle = vehicleRepo.saveAndFlush(savedVehicle);
        }

        entityManager.refresh(savedVehicle);
        return convertToDetailDTO(savedVehicle);
    }

    /**
     * 7. 修改車輛資料 (支援圖片檔案覆蓋/更新)
     */
    @Transactional
    public VehicleDetailDTO update(String vehicleId, VehicleUpdateRequestDTO request, MultipartFile image) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        // 1. 更新基本屬性
        if (request.getBrand() != null)
            vehicle.setBrand(request.getBrand());
        if (request.getModelName() != null)
            vehicle.setModelName(request.getModelName());
        if (request.getManufactureYear() != null)
            vehicle.setManufactureYear(request.getManufactureYear());
        if (request.getLicensePlate() != null)
            vehicle.setLicensePlate(request.getLicensePlate());
        if (request.getMileage() != null)
            vehicle.setMileage(request.getMileage());
        if (request.getDisplacement() != null)
            vehicle.setDisplacement(request.getDisplacement());
        if (request.getColor() != null)
            vehicle.setColor(request.getColor());

        // 驗證 VIN
        if (request.getVin() != null && !request.getVin().trim().isEmpty()) {
            String newVin = request.getVin().trim();
            if (!newVin.equalsIgnoreCase(vehicle.getVin())) {
                if (vehicleRepo.existsByVin(newVin)) {
                    throw new DuplicateVinException(newVin);
                }
                vehicle.setVin(newVin);
            }
        }

        // 當收車價格變更時更新，並強制重新計算建議售價
        if (request.getPurchasePrice() != null) {
            vehicle.setPurchasePrice(request.getPurchasePrice());
        }

        if (request.getNote() != null)
            vehicle.setNote(request.getNote());
        if (request.getCurrentStatus() != null && !request.getCurrentStatus().trim().isEmpty())
            vehicle.setCurrentStatus(parseVehicleStatus(request.getCurrentStatus()));
        if (request.getFuelType() != null)
            vehicle.setFuelType(request.getFuelType());
        if (request.getCertificationStatus() != null)
            vehicle.setCertificationStatus(request.getCertificationStatus());

        // 無論前端傳什麼，都強制根據最新狀態重新計算建議售價
        refreshSuggestedPrice(vehicle);

        // 2. 處理新上傳圖片
        if (image != null && !image.isEmpty()) {
            String newImageUrl = saveUploadedFile(image, vehicleId);

            if (vehicle.getImages() == null) {
                vehicle.setImages(new ArrayList<>());
            }

            if (!vehicle.getImages().isEmpty()) {
                VehicleImage mainImg = vehicle.getImages().get(0);
                mainImg.setImageUrl(newImageUrl);
            } else {
                VehicleImage newImgEntity = new VehicleImage();
                newImgEntity.setImageUrl(newImageUrl);
                newImgEntity.setVehicle(vehicle);
                newImgEntity.setIsMain(true);
                newImgEntity.setDisplayOrder(1);
                vehicle.getImages().add(newImgEntity);
            }
        }

        Vehicles updatedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(updatedVehicle);
        return convertToDetailDTO(updatedVehicle);
    }

    /**
     * 依車牌查詢車輛 (使用彈性比對，並結合訂單連動鎖定機制)
     */
    public VehiclePlateQueryDto searchByPlate(String plate) {
        if (plate == null || plate.trim().isEmpty()) {
            throw new IllegalArgumentException("請輸入車牌號碼");
        }

        // 1. 查詢車輛
        Vehicles vehicle = vehicleRepo.findByFlexibleLicensePlate(plate.trim())
                .orElseThrow(() -> new RuntimeException("查無此車牌 [" + plate + "] 之車輛資料"));

        // 2. 判斷車輛狀態與不可用原因
        AvailabilityResult result = checkVehicleAvailability(vehicle);

        // 3. 組裝 DTO 回傳
        return VehiclePlateQueryDto.builder()
                .vehicleId(vehicle.getVehicleId())
                .brand(vehicle.getBrand())
                .modelName(vehicle.getModelName())
                .color(vehicle.getColor())
                .manufactureYear(vehicle.getManufactureYear())
                .licensePlate(vehicle.getLicensePlate())
                .suggestedPrice(vehicle.getSuggestedPrice())
                .available(result.isAvailable())
                .unavailableReason(result.getReason())
                .build();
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

    // ── 🌟 車輛照片獨立管理功能 ──

    /**
     * 10. 批次上傳車輛照片
     */
    @Transactional
    public VehicleDetailDTO uploadImages(String vehicleId, MultipartFile[] files) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        if (files != null && files.length > 0) {
            if (vehicle.getImages() == null) {
                vehicle.setImages(new ArrayList<>());
            }

            int currentOrder = vehicle.getImages().size();
            boolean hasMain = vehicle.getImages().stream().anyMatch(img -> Boolean.TRUE.equals(img.getIsMain()));

            for (MultipartFile file : files) {
                if (file.isEmpty())
                    continue;

                String imageUrl = saveUploadedFile(file, vehicleId);

                VehicleImage image = new VehicleImage();
                image.setVehicle(vehicle);
                image.setImageUrl(imageUrl);
                image.setDisplayOrder(++currentOrder);

                // 如果目前沒有主圖，把第一張設為主圖
                if (!hasMain) {
                    image.setIsMain(true);
                    hasMain = true;
                } else {
                    image.setIsMain(false);
                }

                vehicle.getImages().add(image);
            }

            vehicleRepo.saveAndFlush(vehicle);
            entityManager.refresh(vehicle);
        }

        return convertToDetailDTO(vehicle);
    }

    /**
     * 11. 刪除指定的單張照片
     */
    @Transactional
    public VehicleDetailDTO deleteImage(String vehicleId, Long imageId) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        VehicleImage targetImage = imageRepo.findById(imageId)
                .orElseThrow(() -> new IllegalArgumentException("找不到圖片 ID: " + imageId));

        if (!targetImage.getVehicle().getVehicleId().equals(vehicleId)) {
            throw new IllegalArgumentException("此照片不屬於該車輛！");
        }

        if (vehicle.getImages() != null) {
            vehicle.getImages().remove(targetImage);
        }

        imageRepo.delete(targetImage);
        imageRepo.flush();

        Vehicles updatedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(updatedVehicle);

        return convertToDetailDTO(updatedVehicle);
    }

    // ── 「整備紀錄」獨立 CRUD 功能 ──

    public VehicleMaintenanceDTO getMaintenance(String vehicleId, String maintenanceId) {
        vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        VehicleMaintenance record = maintenanceRepo.findByMaintenanceId(maintenanceId)
                .orElseThrow(() -> new IllegalArgumentException("找不到該筆整備紀錄 ID: " + maintenanceId));

        if (record.getVehicle() == null || !record.getVehicle().getVehicleId().equals(vehicleId)) {
            throw new IllegalArgumentException("此整備紀錄不屬於車籍編號為 " + vehicleId + " 的車輛！");
        }

        return convertToMaintenanceDTO(record);
    }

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

        maintenanceRepo.saveAndFlush(newRecord);

        // 🌟 1. 重新更新車輛內部的 maintenanceRecords 列表以獲得最新狀態
        // (如果雙向關聯沒有自動同步，可手動加進 list 中)
        if (vehicle.getMaintenanceRecords() == null) {
            vehicle.setMaintenanceRecords(new ArrayList<>());
        }
        vehicle.getMaintenanceRecords().add(newRecord);

        // 🌟 2. 觸發自動切換車輛狀態與重新計算價格
        autoUpdateVehicleStatus(vehicle);
        refreshSuggestedPrice(vehicle);

        Vehicles savedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(savedVehicle);

        return convertToDetailDTO(savedVehicle);
    }

    @Transactional
    public VehicleDetailDTO updateMaintenance(String vehicleId, String maintenanceId,
            VehicleMaintenanceRequestDTO request) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        VehicleMaintenance record = maintenanceRepo.findByMaintenanceId(maintenanceId)
                .orElseThrow(() -> new IllegalArgumentException("找不到該筆整備紀錄 ID: " + maintenanceId));

        if (!record.getVehicle().getVehicleId().equals(vehicleId)) {
            throw new IllegalArgumentException("此整備紀錄不屬於該車輛，無法修改！");
        }

        record.setVendorName(request.getVendorName());
        record.setItemDescription(request.getItemDescription());
        record.setCost(request.getCost());
        record.setStartDate(request.getStartDate());
        record.setCompletionDate(request.getCompletionDate());
        record.setMaintenanceStatus(request.getMaintenanceStatus());

        // 🌟 觸發自動切換車輛狀態與重新計算價格
        autoUpdateVehicleStatus(vehicle);
        refreshSuggestedPrice(vehicle);

        Vehicles updatedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(updatedVehicle);

        return convertToDetailDTO(updatedVehicle);
    }

    @Transactional
    public VehicleDetailDTO deleteMaintenance(String vehicleId, String maintenanceId) {
        Vehicles vehicle = vehicleRepo.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        VehicleMaintenance record = maintenanceRepo.findByMaintenanceId(maintenanceId)
                .orElseThrow(() -> new IllegalArgumentException("找不到該筆整備紀錄 ID: " + maintenanceId));

        if (!record.getVehicle().getVehicleId().equals(vehicleId)) {
            throw new IllegalArgumentException("此整備紀錄不屬於該車輛，無法進行刪除！");
        }

        if (vehicle.getMaintenanceRecords() != null) {
            vehicle.getMaintenanceRecords().remove(record);
        }

        maintenanceRepo.delete(record);
        maintenanceRepo.flush();

        // 🌟 刪除整備紀錄後，同樣觸發自動切換車輛狀態與重新計算價格
        autoUpdateVehicleStatus(vehicle);
        refreshSuggestedPrice(vehicle);

        Vehicles updatedVehicle = vehicleRepo.saveAndFlush(vehicle);
        entityManager.refresh(updatedVehicle);

        return convertToDetailDTO(updatedVehicle);
    }
    // ── 內部私有輔助類別與方法 ──

    /**
     * 修改後的圖片儲存邏輯 (方案 B：固定儲存為 main.jpg 並覆蓋舊檔)
     */
    private String saveUploadedFile(MultipartFile file, String vehicleId) {
        try {
            String projectPath = System.getProperty("user.dir");
            String uploadDir = projectPath + File.separator + "src" + File.separator + "main"
                    + File.separator + "resources" + File.separator + "static"
                    + File.separator + "assets" + File.separator + "images"
                    + File.separator + "vehicles" + File.separator + vehicleId + File.separator;

            File dir = new File(uploadDir);
            if (!dir.exists()) {
                dir.mkdirs();
            }

            // 🌟 1. 取得副檔名 (預設 .jpg)
            String originalFilename = file.getOriginalFilename();
            String extension = (originalFilename != null && originalFilename.contains("."))
                    ? originalFilename.substring(originalFilename.lastIndexOf("."))
                    : ".jpg";

            // 🌟 2. 固定檔名為 main (例如: main.jpg)
            String newFilename = "main" + extension;

            File destFile = new File(dir, newFilename);

            // 🌟 3. 如果檔案已存在，先刪除舊圖 (確保徹底覆蓋)
            if (destFile.exists()) {
                destFile.delete();
            }

            // 寫入新圖檔
            file.transferTo(destFile);

            return "/assets/images/vehicles/" + vehicleId + "/" + newFilename;
        } catch (IOException e) {
            throw new RuntimeException("圖片檔案儲存失敗：" + e.getMessage(), e);
        }
    }

    private static class AvailabilityResult {
        private final boolean available;
        private final String reason;

        public AvailabilityResult(boolean available, String reason) {
            this.available = available;
            this.reason = reason;
        }

        public boolean isAvailable() {
            return available;
        }

        public String getReason() {
            return reason;
        }
    }

    private AvailabilityResult checkVehicleAvailability(Vehicles vehicle) {
        List<OrderStatus> lockingStatuses = Arrays.asList(OrderStatus.PENDING, OrderStatus.COMPLETED);

        boolean hasLockingOrder = orderRepository
                .findFirstByVehicleIdAndOrderStatusIn(vehicle.getVehicleId(), lockingStatuses)
                .isPresent();

        if (hasLockingOrder) {
            return new AvailabilityResult(false, "該車輛已有進行中（待處理）或已成交之訂單，暫無法販售");
        }

        VehicleStatus status = vehicle.getCurrentStatus();

        if (status == VehicleStatus.STOCK) {
            return new AvailabilityResult(true, null);
        } else if (status == VehicleStatus.PREPARING) {
            return new AvailabilityResult(true, "該車輛正在整備中，可交易但須等整備完成才可交車");
        } else if (status == VehicleStatus.SOLD) {
            return new AvailabilityResult(false, "該車輛已售出");
        } else {
            return new AvailabilityResult(false, "該車輛目前狀態為：" + status);
        }
    }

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
                            .build())
                    .collect(Collectors.toList());
        }

        String statusStr = vehicle.getCurrentStatus() != null
                ? vehicle.getCurrentStatus().name()
                : "STOCK";

        List<VehicleMaintenanceDTO> maintenanceDTOs = new ArrayList<>();

        if (vehicle.getMaintenanceRecords() != null) {
            maintenanceDTOs = vehicle.getMaintenanceRecords()
                    .stream()
                    .map(this::convertToMaintenanceDTO)
                    .collect(Collectors.toList());
        }

        BigDecimal purchasePrice = vehicle.getPurchasePrice();
        BigDecimal suggestedPrice = vehicle.getSuggestedPrice();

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
                .purchasePrice(purchasePrice)
                .suggestedPrice(suggestedPrice)
                .currentStatus(statusStr)
                .certificationStatus(vehicle.getCertificationStatus())
                .fuelType(vehicle.getFuelType())
                .images(imageDTOs)
                .maintenanceRecords(maintenanceDTOs)
                .build();
    }

    private void refreshSuggestedPrice(Vehicles vehicle) {
        BigDecimal purchasePrice = vehicle.getPurchasePrice();
        if (purchasePrice == null) {
            purchasePrice = BigDecimal.ZERO;
        }

        BigDecimal maintenanceTotal = BigDecimal.ZERO;
        if (vehicle.getVehicleId() != null) {
            BigDecimal dbTotal = maintenanceRepo.getTotalMaintenanceCost(vehicle.getVehicleId());
            if (dbTotal != null) {
                maintenanceTotal = dbTotal;
            }
        }

        BigDecimal suggestedPrice = purchasePrice
                .multiply(new BigDecimal("1.15"))
                .add(maintenanceTotal)
                .setScale(0, RoundingMode.HALF_UP);

        vehicle.setSuggestedPrice(suggestedPrice);
    }

    /**
     * 💡 自動檢查並更新車輛狀態：
     * 如果車輛目前為「整備中(PREPARING)」，且所有整備紀錄皆為「已完成(COMPLETED)」，
     * 自動將車輛狀態更新為「販售中(STOCK)」。
     */
    private void autoUpdateVehicleStatus(Vehicles vehicle) {
        if (vehicle == null)
            return;

        List<VehicleMaintenance> records = vehicle.getMaintenanceRecords();

        // 只有當「有整備紀錄」且「每一筆狀態都是 COMPLETED (不區分大小寫)」時才符合完成條件
        boolean isAllCompleted = records != null && !records.isEmpty() &&
                records.stream().allMatch(m -> "COMPLETED".equalsIgnoreCase(m.getMaintenanceStatus()));

        // 情境 A：當前是「整備中」，且所有紀錄都已完成 -> 自動切換為「販售中 (STOCK)」
        if (vehicle.getCurrentStatus() == VehicleStatus.PREPARING && isAllCompleted) {
            vehicle.setCurrentStatus(VehicleStatus.STOCK);
        }
        // 情境 B (可選/視業務需求)：如果原本是「販售中」，但又被新增/修改了尚未完成的整備紀錄 -> 自動改回「整備中 (PREPARING)」
        else if (vehicle.getCurrentStatus() == VehicleStatus.STOCK && !isAllCompleted && records != null
                && !records.isEmpty()) {
            vehicle.setCurrentStatus(VehicleStatus.PREPARING);
        }
    }

}