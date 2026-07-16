package com.example.termproject.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.security.core.Authentication;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.AuthPrincipal;
import com.example.termproject.dto.SalespersonCustomerResponse;
import com.example.termproject.service.SalespersonCustomerService;
import com.example.termproject.service.SalesProfileService;

/**
 * 業務客戶工作台 API。
 *
 * <p>與既有 SalespersonController 分離，避免影響已完成的業務 CRUD。</p>
 */
@RestController
@RequestMapping("/api/sales/salespersons")
public class SalespersonCustomerController {

    private final SalespersonCustomerService salespersonCustomerService;
    private final SalesProfileService salesProfileService;

    public SalespersonCustomerController(
            SalespersonCustomerService salespersonCustomerService,
            SalesProfileService salesProfileService) {

        this.salespersonCustomerService =
                salespersonCustomerService;
        this.salesProfileService = salesProfileService;
    }

    @GetMapping("/{salespersonId}/customers")
    public List<SalespersonCustomerResponse> getSalespersonCustomers(
            @PathVariable String salespersonId,
            Authentication authentication) {

        assertSalespersonScope(salespersonId, authentication);

        return salespersonCustomerService
                .getCurrentCustomers(salespersonId);
    }

    private void assertSalespersonScope(
            String salespersonId,
            Authentication authentication) {

        AuthPrincipal principal = (AuthPrincipal) authentication.getPrincipal();
        if (!"SALES".equalsIgnoreCase(principal.roleCode())) {
            return;
        }

        String ownSalespersonId = salesProfileService
                .getSalespersonId(principal.employeeId());
        if (!ownSalespersonId.equalsIgnoreCase(salespersonId)) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "不可查看其他業務的客戶資料");
        }
    }
}
