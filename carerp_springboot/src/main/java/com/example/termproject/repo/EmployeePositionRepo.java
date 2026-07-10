package com.example.termproject.repo;

import com.example.termproject.entity.EmployeePosition;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
@Repository
public interface EmployeePositionRepo extends JpaRepository<EmployeePosition, Byte> {

    Optional<EmployeePosition> findByPositionName(String positionName);
}