package com.example.termproject.service;

import com.example.termproject.dto.SalesProfileResponse;
import com.example.termproject.entity.Employees;
import com.example.termproject.entity.Salesperson;
import com.example.termproject.repo.EmployeeRepo;
import com.example.termproject.repo.SalespersonRepo;

import lombok.RequiredArgsConstructor;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class SalesProfileService {

    private final EmployeeRepo employeeRepo;
    private final SalespersonRepo salespersonRepo;

    @Transactional(readOnly = true)
    public SalesProfileResponse getMyProfile(String employeeId) {

        Employees employee = employeeRepo
                .findByEmployeeId(employeeId)
                .orElseThrow(() ->
                        new RuntimeException("找不到員工資料")
                );

        Salesperson salesperson = salespersonRepo
                .findByEmployeeId(employeeId)
                .orElseThrow(() ->
                        new RuntimeException("此員工尚未建立業務身分")
                );

        return new SalesProfileResponse(
                salesperson.getSalespersonId(),
                employee.getEmployeeId(),
                employee.getEmployeeName(),
                employee.getEmployeePhone(),
                employee.getEmployeeEmail(),
                employee.getPosition().getPositionName(),
                employee.getEmploymentStatus(),
                salesperson.getMaxActiveOpportunities(),
                salesperson.getAcceptingAssignments()
        );
    }

    @Transactional(readOnly = true)
    public String getSalespersonId(String employeeId) {
        return salespersonRepo.findByEmployeeId(employeeId)
                .map(Salesperson::getSalespersonId)
                .orElseThrow(() ->
                        new RuntimeException("此員工尚未建立業務身分")
                );
    }
}
