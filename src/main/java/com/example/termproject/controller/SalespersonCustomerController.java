package com.example.termproject.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.SalespersonCustomerResponse;
import com.example.termproject.service.SalespersonCustomerService;

/**
 * 業務客戶工作台 API。
 *
 * <p>與既有 SalespersonController 分離，避免影響已完成的業務 CRUD。</p>
 */
@RestController
@RequestMapping("/api/sales/salespersons")
public class SalespersonCustomerController {

    private final SalespersonCustomerService salespersonCustomerService;

    public SalespersonCustomerController(
            SalespersonCustomerService salespersonCustomerService) {

        this.salespersonCustomerService =
                salespersonCustomerService;
    }

    @GetMapping("/{salespersonId}/customers")
    public List<SalespersonCustomerResponse> getSalespersonCustomers(
            @PathVariable String salespersonId) {

        return salespersonCustomerService
                .getCurrentCustomers(salespersonId);
    }
}
