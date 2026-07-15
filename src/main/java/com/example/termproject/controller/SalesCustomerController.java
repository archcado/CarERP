package com.example.termproject.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.UnassignedCustomerResponse;
import com.example.termproject.service.CustomerAssignmentService;

@RestController
@RequestMapping("/api/sales/customers")
public class SalesCustomerController {

    private final CustomerAssignmentService customerAssignmentService;

    public SalesCustomerController(
            CustomerAssignmentService customerAssignmentService) {

        this.customerAssignmentService = customerAssignmentService;
    }

    @GetMapping("/unassigned")
    public List<UnassignedCustomerResponse> getUnassignedCustomers() {
        return customerAssignmentService.getUnassignedCustomers();
    }
}
