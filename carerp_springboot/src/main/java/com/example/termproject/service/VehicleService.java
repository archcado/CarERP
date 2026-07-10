package com.example.termproject.service;

import com.example.termproject.dto.*;
import com.example.termproject.entity.Vehicles;
import com.example.termproject.entity.VehicleStatus;
import com.example.termproject.exception.DuplicateVinException;
import com.example.termproject.exception.VehicleNotFoundException;
import com.example.termproject.repo.VehicleRepo;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

@Service
public class VehicleService {

    @Autowired
    private VehicleRepo vehicleRepository;

    @PersistenceContext
    private EntityManager entityManager;

    /**
     * 對應前端「車輛管理」頁面的 販售中(#vehicleList) 區塊。
     */
    public List<VehicleListItemDTO> getForSaleList() {
        return vehicleRepository.findByCurrentStatusNotOrderByVehicleSeqDesc(VehicleStatus.SOLD)
                .stream()
                .map(VehicleListItemDTO::from)
                .toList();
    }

    /**
     * 對應前端「車輛管理」頁面的 已成交(#soldList) 區塊。
     */
    public List<VehicleListItemDTO> getSoldList() {
        return vehicleRepository.findByCurrentStatusOrderByVehicleSeqDesc(VehicleStatus.SOLD)
                .stream()
                .map(VehicleListItemDTO::from)
                .toList();
    }

    /**
     * 對應「車籍資料」頁面依狀態篩選（filterVehicles()）。
     */
    public List<VehicleListItemDTO> getByStatus(VehicleStatus status) {
        return vehicleRepository.findAllByCurrentStatus(status)
                .stream()
                .map(VehicleListItemDTO::from)
                .toList();
    }

    public List<VehicleListItemDTO> getAll() {
        return vehicleRepository.findAll()
                .stream()
                .map(VehicleListItemDTO::from)
                .toList();
    }

    public VehicleDetailDTO getByVehicleId(String vehicleId) {
        return VehicleDetailDTO.from(findEntityOrThrow(vehicleId));
    }

    @Transactional
    public VehicleDetailDTO create(VehicleCreateRequestDTO request) {
        // 檢查重複的 VIN
        if (vehicleRepository.existsByVin(request.getVin())) {
            throw new DuplicateVinException(request.getVin());
        }

        // 使用 Lombok 的無參數建構式建立實體，並透過 Getter 將資料塞入
        Vehicles vehicle = new Vehicles();
        vehicle.setVin(request.getVin());
        vehicle.setLicensePlate(request.getLicensePlate());
        vehicle.setBrand(request.getBrand());
        vehicle.setModelName(request.getModelName());
        vehicle.setManufactureYear(request.getManufactureYear());
        vehicle.setColor(request.getColor());
        vehicle.setDisplacement(request.getDisplacement());
        vehicle.setMileage(request.getMileage() != null ? request.getMileage() : 0);
        vehicle.setNote(request.getNote());
        vehicle.setPrice(request.getPrice()); // 這裡原本就寫得很對！
        vehicle.setCurrentStatus(VehicleStatus.STOCK); // 預設狀態為在庫

        // 存檔並刷新，確保拿到 SQL Server 的計算欄位與時間戳記
        vehicleRepository.saveAndFlush(vehicle);
        entityManager.refresh(vehicle);

        return VehicleDetailDTO.from(vehicle);
    }

    @Transactional
    public VehicleDetailDTO update(String vehicleId, VehicleUpdateRequestDTO request) {
        Vehicles vehicle = findEntityOrThrow(vehicleId);

        vehicle.setLicensePlate(request.getLicensePlate());
        vehicle.setBrand(request.getBrand());
        vehicle.setModelName(request.getModelName());
        vehicle.setManufactureYear(request.getManufactureYear());
        vehicle.setColor(request.getColor());
        vehicle.setDisplacement(request.getDisplacement());
        vehicle.setMileage(request.getMileage());
        vehicle.setNote(request.getNote());
        vehicle.setPrice(request.getPrice()); // ✨ 核心核心：補上這一行，編輯金額才會被寫入資料庫！

        vehicleRepository.saveAndFlush(vehicle);
        entityManager.refresh(vehicle);

        return VehicleDetailDTO.from(vehicle);
    }

    /**
     * 單獨變更車輛狀態。
     */
    @Transactional
    public VehicleDetailDTO updateStatus(String vehicleId, VehicleStatusUpdateRequestDTO request) {
        Vehicles vehicle = findEntityOrThrow(vehicleId);
        vehicle.setCurrentStatus(request.getCurrentStatus());

        vehicleRepository.saveAndFlush(vehicle);
        entityManager.refresh(vehicle);

        return VehicleDetailDTO.from(vehicle);
    }

    @Transactional
    public void delete(String vehicleId) {
        Vehicles vehicle = findEntityOrThrow(vehicleId);
        vehicleRepository.delete(vehicle);
    }

    private Vehicles findEntityOrThrow(String vehicleId) {
        return vehicleRepository.findByVehicleId(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));
    }
}