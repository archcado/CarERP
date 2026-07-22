package com.example.termproject.repo;

import com.example.termproject.entity.EmployeePosition;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.List;

public interface EmployeePositionRepo
        extends JpaRepository<EmployeePosition, Byte> {

    Optional<EmployeePosition> findByPositionName(String positionName);

    boolean existsByPositionName(String positionName);

    List<EmployeePosition> findAllByOrderByPositionName();
}
