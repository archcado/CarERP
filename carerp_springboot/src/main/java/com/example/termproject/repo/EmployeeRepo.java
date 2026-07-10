package com.example.termproject.repo;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
<<<<<<< HEAD

import com.example.termproject.entity.Employees;

public interface EmployeeRepo extends JpaRepository<Employees, Integer>{
	Optional<Employees> findByAccount(String account);
	
}
=======
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.Employees;

@Repository
public interface EmployeeRepo extends JpaRepository<Employees, Integer> {

    Optional<Employees> findByAccount(String account);

    Optional<Employees> findByEmployeeId(String employeeId);

    Optional<Employees> findByEmployeeEmail(String employeeEmail);

    boolean existsByEmployeeEmail(String employeeEmail);
}
>>>>>>> login
