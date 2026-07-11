package com.example.termproject.repo;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.example.termproject.entity.Salesperson;

public interface SalespersonRepository extends JpaRepository<Salesperson, String> {

	@Query("""
		select s
		from Salesperson s
		join fetch s.employee
		order by s.salespersonId asc
	""")
	List<Salesperson> findAllWithEmployeeOrderBySalespersonIdAsc();

	@Query("""
		select s
		from Salesperson s
		join fetch s.employee
		where s.salespersonId = :salespersonId
	""")
	Optional<Salesperson> findDetailBySalespersonId(@Param("salespersonId") String salespersonId);
}
