package com.example.termproject.repo;

import com.example.termproject.entity.Vehicles;
import com.example.termproject.entity.VehicleStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import java.util.List;
import java.util.Optional;

@Repository
public interface VehicleRepo extends JpaRepository<Vehicles, Integer> {

    // 1. 檢查車身號碼 (VIN) 是否已存在資料庫中
    boolean existsByVin(String vin);

    // 2. 透過 SQL Server 自動生成的 vehicleId (業務編號，如 VH0001) 尋找車輛
    Optional<Vehicles> findByVehicleId(String vehicleId);

    // 3. 撈取狀態「不等於」某狀態的車輛，並依流水號降冪排序（用於販售中清單：STOCK 或 PREPARING）
    List<Vehicles> findByCurrentStatusNotOrderByVehicleSeqDesc(VehicleStatus currentStatus);

    // 4. 撈取狀態「等於」某狀態的車輛，並依流水號降冪排序（用於已成交清單：SOLD）
    List<Vehicles> findByCurrentStatusOrderByVehicleSeqDesc(VehicleStatus currentStatus);

    // 5. 依據特定狀態篩選所有車輛
    List<Vehicles> findAllByCurrentStatus(VehicleStatus currentStatus);
    
    // 6. 精確查詢：忽略大小寫 (例：abc-1234 也能查到 ABC-1234)
    Optional<Vehicles> findByLicensePlateIgnoreCase(String licensePlate);

    // 7. 彈性查詢 (推薦)：自動忽略大小寫與橫線 '-'
    // 這樣使用者輸入 "abc1234" 或 "ABC-1234" 都能順利查到 "ABC-1234"
    @Query
    ("SELECT v FROM Vehicles v WHERE REPLACE(UPPER(v.licensePlate), '-', '') = REPLACE(UPPER(:plate), '-', '')")
    Optional<Vehicles> findByFlexibleLicensePlate(@Param("plate") String plate);
}