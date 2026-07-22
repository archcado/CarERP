package com.example.termproject.repo;

import java.math.BigDecimal;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import com.example.termproject.dto.ProcurementResponse;

@Repository
public class ProcurementQueryRepository {

    private static final String BASE_SELECT = """
            SELECT
                p.procurement_id,
                p.vehicle_id,
                v.license_plate,
                v.vin,
                v.brand,
                v.model_name,
                v.manufacture_year,
                v.color,
                v.displacement,
                v.mileage,
                v.current_status,
                p.procurement_date,
                p.purchase_price,
                p.buyer_employee_id,
                buyer.employee_name AS buyer_employee_name,
                p.seller_type,
                p.seller_name,
                p.seller_id_number,
                p.acquisition_source_code,
                p.is_trade_in,
                p.trade_in_amount,
                p.procurement_status,
                p.approved_by_employee_id,
                approved.employee_name AS approved_by_employee_name,
                p.approved_at,
                p.completed_at,
                p.note,
                p.created_at,
                p.updated_at,
                COALESCE(ms.total_maintenance_cost, 0.00) AS total_maintenance_cost,
                o.order_id,
                ap.accounting_purchase_id
            FROM dbo.procurements p
            INNER JOIN dbo.vehicles v
                    ON v.vehicle_id = p.vehicle_id
            INNER JOIN dbo.employees buyer
                    ON buyer.employee_id = p.buyer_employee_id
            LEFT JOIN dbo.employees approved
                   ON approved.employee_id = p.approved_by_employee_id
            LEFT JOIN (
                SELECT
                    vehicle_id,
                    CAST(SUM(CASE WHEN maintenance_status <> 'CANCELLED' THEN cost ELSE 0 END) AS DECIMAL(14,2)) AS total_maintenance_cost
                FROM dbo.vehicle_maintenance
                GROUP BY vehicle_id
            ) ms
                   ON ms.vehicle_id = p.vehicle_id
            LEFT JOIN dbo.orders o
                   ON o.vehicle_id = p.vehicle_id
            LEFT JOIN dbo.accounting_purchases ap
                   ON ap.procurement_id = p.procurement_id
                  AND ap.source_type = 'PROCUREMENT'
            """;

    private static final String FIND_ALL_SQL = BASE_SELECT + """
            ORDER BY p.procurement_date DESC, p.procurement_id DESC
            """;

    private static final String FIND_BY_ID_SQL = BASE_SELECT + """
            WHERE p.procurement_id = ?
            """;

    private static final String FIND_PURCHASE_PRICE_BY_VEHICLE_ID_SQL = """
            SELECT TOP (1) p.purchase_price
            FROM dbo.procurements p
            WHERE p.vehicle_id = ?
            ORDER BY p.procurement_date DESC, p.procurement_id DESC
            """;

    private final JdbcTemplate jdbcTemplate;

    public ProcurementQueryRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<ProcurementResponse> findAll() {
        return jdbcTemplate.query(FIND_ALL_SQL, PROCUREMENT_ROW_MAPPER);
    }

    public Optional<ProcurementResponse> findByProcurementId(String procurementId) {
        List<ProcurementResponse> rows = jdbcTemplate.query(
                FIND_BY_ID_SQL,
                PROCUREMENT_ROW_MAPPER,
                procurementId);

        return rows.stream().findFirst();
    }

    public Optional<BigDecimal> findPurchasePriceByVehicleId(String vehicleId) {
        List<BigDecimal> rows = jdbcTemplate.query(
                FIND_PURCHASE_PRICE_BY_VEHICLE_ID_SQL,
                (rs, rowNum) -> rs.getBigDecimal("purchase_price"),
                vehicleId);
        return rows.stream().findFirst();
    }

    private static final RowMapper<ProcurementResponse> PROCUREMENT_ROW_MAPPER =
            new RowMapper<>() {
                @Override
                public ProcurementResponse mapRow(ResultSet rs, int rowNum) throws SQLException {
                    return new ProcurementResponse(
                            rs.getString("procurement_id"),
                            rs.getString("vehicle_id"),
                            rs.getString("license_plate"),
                            rs.getString("vin"),
                            rs.getString("brand"),
                            rs.getString("model_name"),
                            getShort(rs, "manufacture_year"),
                            rs.getString("color"),
                            getInteger(rs, "displacement"),
                            getInteger(rs, "mileage"),
                            rs.getString("current_status"),
                            toLocalDate(rs.getDate("procurement_date")),
                            rs.getBigDecimal("purchase_price"),
                            rs.getString("buyer_employee_id"),
                            rs.getString("buyer_employee_name"),
                            rs.getString("seller_type"),
                            rs.getString("seller_name"),
                            rs.getString("seller_id_number"),
                            rs.getString("acquisition_source_code"),
                            rs.getBoolean("is_trade_in"),
                            rs.getBigDecimal("trade_in_amount"),
                            rs.getString("procurement_status"),
                            rs.getString("approved_by_employee_id"),
                            rs.getString("approved_by_employee_name"),
                            toLocalDateTime(rs.getTimestamp("approved_at")),
                            toLocalDateTime(rs.getTimestamp("completed_at")),
                            rs.getString("note"),
                            toLocalDateTime(rs.getTimestamp("created_at")),
                            toLocalDateTime(rs.getTimestamp("updated_at")),
                            rs.getBigDecimal("total_maintenance_cost"),
                            rs.getString("order_id"),
                            rs.getString("accounting_purchase_id"));
                }

                private Short getShort(ResultSet rs, String column) throws SQLException {
                    short value = rs.getShort(column);
                    return rs.wasNull() ? null : value;
                }

                private Integer getInteger(ResultSet rs, String column) throws SQLException {
                    int value = rs.getInt(column);
                    return rs.wasNull() ? null : value;
                }

                private LocalDate toLocalDate(Date date) {
                    return date == null ? null : date.toLocalDate();
                }

                private LocalDateTime toLocalDateTime(Timestamp timestamp) {
                    return timestamp == null ? null : timestamp.toLocalDateTime();
                }
            };
}
