package com.example.termproject.repo;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class VehicleDependencyQueryRepository {

    private static final String SUMMARY_SQL = """
            SELECT
                (SELECT COUNT_BIG(1) FROM dbo.orders WHERE vehicle_id = ?) AS order_count,
                (SELECT COUNT_BIG(1) FROM dbo.procurements WHERE vehicle_id = ?) AS procurement_count,
                (SELECT COUNT_BIG(1) FROM dbo.documents WHERE vehicle_id = ?) AS document_count,
                (SELECT COUNT_BIG(1) FROM dbo.vehicle_maintenance WHERE vehicle_id = ?) AS maintenance_count,
                (SELECT COUNT_BIG(1) FROM dbo.vehicle_images WHERE vehicle_id = ?) AS image_count
            """;

    private final JdbcTemplate jdbcTemplate;

    public VehicleDependencyQueryRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public VehicleDependencySummary findByVehicleId(String vehicleId) {
        return jdbcTemplate.queryForObject(
                SUMMARY_SQL,
                (rs, rowNum) -> new VehicleDependencySummary(
                        rs.getLong("order_count"),
                        rs.getLong("procurement_count"),
                        rs.getLong("document_count"),
                        rs.getLong("maintenance_count"),
                        rs.getLong("image_count")),
                vehicleId, vehicleId, vehicleId, vehicleId, vehicleId);
    }
}
