package com.example.termproject.repo;

import java.time.LocalDate;
import java.util.Optional;

import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class SalespersonCommandRepository {

    private final JdbcTemplate jdbcTemplate;

    public SalespersonCommandRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public Optional<Short> findSalesPositionId() {
        String sql = """
                SELECT TOP (1) position_id
                FROM dbo.employee_positions
                WHERE UPPER(position_code) = 'SALES'
                   OR UPPER(position_name) = 'SALES'
                ORDER BY
                    CASE WHEN UPPER(position_code) = 'SALES' THEN 0 ELSE 1 END,
                    position_id
                """;

        try {
            Integer positionId = jdbcTemplate.queryForObject(sql, Integer.class);
            return positionId == null
                    ? Optional.empty()
                    : Optional.of(positionId.shortValue());
        } catch (EmptyResultDataAccessException ex) {
            return Optional.empty();
        }
    }

    public boolean existsEmployeeEmail(String employeeEmail) {
        if (employeeEmail == null) {
            return false;
        }

        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(*)
                FROM dbo.employees
                WHERE LOWER(employee_email) = LOWER(?)
                """,
                Integer.class,
                employeeEmail);

        return count != null && count > 0;
    }

    public boolean existsEmployeeEmailForOtherSalesperson(
            String employeeEmail,
            String salespersonId) {

        if (employeeEmail == null) {
            return false;
        }

        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(*)
                FROM dbo.employees AS e
                INNER JOIN dbo.salespersons AS s
                    ON s.employee_id = e.employee_id
                WHERE LOWER(e.employee_email) = LOWER(?)
                  AND s.salesperson_id <> ?
                """,
                Integer.class,
                employeeEmail,
                salespersonId);

        return count != null && count > 0;
    }

    public boolean existsNationalId(String nationalId) {
        if (nationalId == null) {
            return false;
        }

        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(*)
                FROM dbo.employees
                WHERE national_id = ?
                """,
                Integer.class,
                nationalId);

        return count != null && count > 0;
    }

    public boolean existsNationalIdForOtherSalesperson(
            String nationalId,
            String salespersonId) {

        if (nationalId == null) {
            return false;
        }

        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(*)
                FROM dbo.employees AS e
                INNER JOIN dbo.salespersons AS s
                    ON s.employee_id = e.employee_id
                WHERE e.national_id = ?
                  AND s.salesperson_id <> ?
                """,
                Integer.class,
                nationalId,
                salespersonId);

        return count != null && count > 0;
    }

    public String insertEmployee(
            String employeeName,
            String nationalId,
            String employeePhone,
            String employeeEmail,
            Short positionId,
            LocalDate hireDate,
            LocalDate birthDate,
            String avatarUrl,
            String note) {

        String sql = """
                INSERT INTO dbo.employees (
                    employee_name,
                    national_id,
                    employee_phone,
                    employee_email,
                    position_id,
                    hire_date,
                    birth_date,
                    avatar_url,
                    note
                )
                OUTPUT INSERTED.employee_id
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """;

        return jdbcTemplate.queryForObject(
                sql,
                String.class,
                employeeName,
                nationalId,
                employeePhone,
                employeeEmail,
                positionId,
                hireDate,
                birthDate,
                avatarUrl,
                note);
    }

    public String insertSalesperson(
            String employeeId,
            Integer maxActiveOpportunities,
            Boolean acceptingAssignments) {

        String sql = """
                INSERT INTO dbo.salespersons (
                    employee_id,
                    max_active_opportunities,
                    accepting_assignments
                )
                OUTPUT INSERTED.salesperson_id
                VALUES (?, ?, ?)
                """;

        return jdbcTemplate.queryForObject(
                sql,
                String.class,
                employeeId,
                maxActiveOpportunities,
                acceptingAssignments);
    }

    public int updateEmployeeBySalespersonId(
            String salespersonId,
            String employeeName,
            String nationalId,
            String employeePhone,
            String employeeEmail,
            LocalDate hireDate,
            LocalDate birthDate,
            String avatarUrl,
            String note) {

        String sql = """
                UPDATE e
                SET
                    e.employee_name = ?,
                    e.national_id = ?,
                    e.employee_phone = ?,
                    e.employee_email = ?,
                    e.hire_date = ?,
                    e.birth_date = ?,
                    e.avatar_url = ?,
                    e.note = ?,
                    e.updated_at = SYSDATETIME()
                FROM dbo.employees AS e
                INNER JOIN dbo.salespersons AS s
                    ON s.employee_id = e.employee_id
                WHERE s.salesperson_id = ?
                """;

        return jdbcTemplate.update(
                sql,
                employeeName,
                nationalId,
                employeePhone,
                employeeEmail,
                hireDate,
                birthDate,
                avatarUrl,
                note,
                salespersonId);
    }

    public int updateSalesperson(
            String salespersonId,
            Integer maxActiveOpportunities,
            Boolean acceptingAssignments) {

        String sql = """
                UPDATE dbo.salespersons
                SET
                    max_active_opportunities = ?,
                    accepting_assignments = ?,
                    updated_at = SYSDATETIME()
                WHERE salesperson_id = ?
                """;

        return jdbcTemplate.update(
                sql,
                maxActiveOpportunities,
                acceptingAssignments,
                salespersonId);
    }

    public int updateAssignmentStatus(
            String salespersonId,
            Boolean acceptingAssignments) {

        String sql = """
                UPDATE dbo.salespersons
                SET
                    accepting_assignments = ?,
                    updated_at = SYSDATETIME()
                WHERE salesperson_id = ?
                """;

        return jdbcTemplate.update(
                sql,
                acceptingAssignments,
                salespersonId);
    }
}
