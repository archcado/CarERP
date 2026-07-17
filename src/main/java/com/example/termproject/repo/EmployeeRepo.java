package com.example.termproject.repo;

import java.util.Optional;
import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.Employees;

@Repository
public interface EmployeeRepo extends JpaRepository<Employees, String> {

    Optional<Employees> findByEmployeeId(String employeeId);

    Optional<Employees> findByEmployeeEmail(String employeeEmail);

    boolean existsByEmployeeEmail(String employeeEmail);

    List<Employees> findAllByEmploymentStatusIgnoreCaseOrderByEmployeeId(String employmentStatus);
}
