package com.example.termproject.repo;

import com.example.termproject.entity.VehicleMaintenance;
// 修正此處的 import：將 JDBC 改為 JPA
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query; 
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.util.Optional;

@Repository
public interface VehicleMaintenanceRepo extends JpaRepository<VehicleMaintenance, Long> {
    // 透過整備編號直接尋找紀錄
    Optional<VehicleMaintenance> findByMaintenanceId(String maintenanceId);

    /**
     * 計算指定車輛的整備總額
     */
    @Query("""
        SELECT COALESCE(SUM(vm.cost), 0)
        FROM VehicleMaintenance vm
        WHERE vm.vehicle.vehicleId = :vehicleId
    """)
    BigDecimal getTotalMaintenanceCost(@Param("vehicleId") String vehicleId);
}