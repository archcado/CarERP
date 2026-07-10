package com.example.termproject.service;

import java.util.Optional;

import org.springframework.stereotype.Service;

import com.example.termproject.entity.Employees;
import com.example.termproject.repo.EmployeeRepo;

@Service
public class EmployeeService {
<<<<<<< HEAD
	private final EmployeeRepo employeeRepo;
	
	public EmployeeService(EmployeeRepo employeeRepo) {
		this.employeeRepo = employeeRepo;
	}
	
	public boolean login(String account, String password) {
		Optional<Employees> opt = employeeRepo.findByAccount(account);
		
		if(opt.isEmpty()) {
			return false;
		}
		
		Employees emp = opt.get();
	
		return password.equals(emp.getPassword());
	}
}
=======

    private final EmployeeRepo employeeRepo;

    public EmployeeService(EmployeeRepo employeeRepo) {
        this.employeeRepo = employeeRepo;
    }

    public boolean login(String account, String password) {
        Optional<Employees> opt = employeeRepo.findByAccount(account);

        if (opt.isEmpty()) {
            return false;
        }

        Employees emp = opt.get();

        return password.equals(emp.getPasswordHash());
    }

    public Optional<Employees> loginAndGetEmployee(String account, String password) {
        Optional<Employees> opt = employeeRepo.findByAccount(account);

        if (opt.isEmpty()) {
            return Optional.empty();
        }

        Employees emp = opt.get();

        if (!password.equals(emp.getPasswordHash())) {
            return Optional.empty();
        }

        return Optional.of(emp);
    }
}
>>>>>>> login
