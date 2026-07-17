package com.example.termproject.repo;

import com.example.termproject.entity.VehicleMaintenance;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface VehicleMaintenanceRepo extends JpaRepository<VehicleMaintenance, Long> {
    // 透過整備編號直接尋找紀錄
    Optional<VehicleMaintenance> findByMaintenanceId(String maintenanceId);

}