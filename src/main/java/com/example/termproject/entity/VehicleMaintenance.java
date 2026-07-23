package com.example.termproject.entity;

import jakarta.persistence.*;
import lombok.*;
import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "vehicle_maintenance")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@ToString(exclude = "vehicle") // 避免 Lombok 雙向 toString 導致 StackOverflow
public class VehicleMaintenance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "maintenance_seq")
    private Long maintenanceSeq;

    // 💡 關鍵修改在這裡：加上 insertable = false, updatable = false
    // 告訴 JPA 新增與修改時，不要寫入 maintenance_id，交給資料庫（計算欄位/Trigger）處理！
    @Column(name = "maintenance_id", insertable = false, updatable = false)
    @Generated // 告訴 Hibernate 在 insert 結束後，重新去資料庫 select 把自動產生的 maintenanceId 抓回來
    private String maintenanceId;

    // 雙向關聯：指向車輛主表（以 vehicle_id 欄位進行關聯）
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "vehicle_id", referencedColumnName = "vehicle_id", nullable = false)
    private Vehicles vehicle;

    @Column(name = "vendor_name", nullable = false, length = 100)
    private String vendorName;

    @Column(name = "item_description", nullable = false, length = 500)
    private String itemDescription;

    @Column(name = "cost", nullable = false)
    private BigDecimal cost;

    @Column(name = "start_date", nullable = false)
    private LocalDate startDate;

    @Column(name = "completion_date")
    private LocalDate completionDate;

    @Column(name = "maintenance_status", nullable = false, length = 30)
    private String maintenanceStatus; // 例如: "UNDER_MAINTENANCE" (整備中), "COMPLETED" (已完成)
}