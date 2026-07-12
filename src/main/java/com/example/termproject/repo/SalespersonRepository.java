package com.example.termproject.repo;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.example.termproject.entity.Salesperson;
import com.example.termproject.repo.projection.SalespersonDetailProjection;
import com.example.termproject.repo.projection.SalespersonListProjection;

public interface SalespersonRepository extends JpaRepository<Salesperson, String> {

	@Query(value = """
			SELECT
			    s.salesperson_id AS salespersonId,
			    s.employee_id AS employeeId,
			    e.employee_name AS employeeName,
			    e.employee_email AS employeeEmail,
			    e.employee_phone AS employeePhone,
			    ep.position_code AS positionCode,
			    ep.position_name AS positionName,
			    e.employment_status AS employmentStatus,
			    s.max_active_opportunities AS maxActiveOpportunities,
			    s.accepting_assignments AS acceptingAssignments,
			    e.hire_date AS hireDate,
			    e.birth_date AS birthDate,
			    e.avatar_url AS avatarUrl,
			    e.terminated_at AS terminatedAt,
			    s.note AS note
			FROM dbo.salespersons s
			JOIN dbo.employees e ON e.employee_id = s.employee_id
			JOIN dbo.employee_positions ep ON ep.position_id = e.position_id
			ORDER BY s.salesperson_id ASC
			""", nativeQuery = true)
	List<SalespersonListProjection> findAllSalespersons();

	@Query(value = """
			SELECT
			    s.salesperson_id AS salespersonId,
			    s.employee_id AS employeeId,
			    e.employee_name AS employeeName,
			    e.employee_email AS employeeEmail,
			    e.employee_phone AS employeePhone,
			    e.national_id AS nationalId,
			    ep.position_code AS positionCode,
			    ep.position_name AS positionName,
			    e.employment_status AS employmentStatus,
			    s.max_active_opportunities AS maxActiveOpportunities,
			    s.accepting_assignments AS acceptingAssignments,
			    e.hire_date AS hireDate,
			    e.birth_date AS birthDate,
			    e.avatar_url AS avatarUrl,
			    e.terminated_at AS terminatedAt,
			    s.note AS note,
			    s.created_at AS createdAt,
			    s.updated_at AS updatedAt
			FROM dbo.salespersons s
			JOIN dbo.employees e ON e.employee_id = s.employee_id
			JOIN dbo.employee_positions ep ON ep.position_id = e.position_id
			WHERE s.salesperson_id = :salespersonId
			""", nativeQuery = true)
	Optional<SalespersonDetailProjection> findDetailBySalespersonId(
			@Param("salespersonId") String salespersonId);
}
