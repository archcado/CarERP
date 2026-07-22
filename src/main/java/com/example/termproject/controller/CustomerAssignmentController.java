package com.example.termproject.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.CreateCustomerAssignmentRequest;
import com.example.termproject.dto.CustomerAssignmentResponse;
import com.example.termproject.dto.CustomerAssignmentSummaryResponse;
import com.example.termproject.dto.ReassignCustomerRequest;
import com.example.termproject.dto.UnassignedCustomerResponse;
import com.example.termproject.service.CustomerAssignmentService;

@RestController
@RequestMapping("/api/sales/customer-assignments")
@PreAuthorize("hasRole('ADMIN')")
public class CustomerAssignmentController {

    private final CustomerAssignmentService customerAssignmentService;

    public CustomerAssignmentController(
            CustomerAssignmentService customerAssignmentService) {

        this.customerAssignmentService = customerAssignmentService;
    }

    @GetMapping("/unassigned")
    public List<UnassignedCustomerResponse> getUnassignedCustomers() {
        return customerAssignmentService.getUnassignedCustomers();
    }

    @GetMapping("/summary")
    public CustomerAssignmentSummaryResponse getSummary() {
        return customerAssignmentService.getSummary();
    }

    @GetMapping
    public List<CustomerAssignmentResponse> getAssignments(
            @RequestParam(name = "salespersonId", required = false)
            String salespersonId,
            @RequestParam(name = "customerId", required = false)
            String customerId) {

        return customerAssignmentService.getAssignments(
                salespersonId,
                customerId);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public CustomerAssignmentResponse createAssignment(
            @RequestBody CreateCustomerAssignmentRequest request) {

        return customerAssignmentService.createAssignment(request);
    }

    @PutMapping("/{assignmentId}/reassign")
    public CustomerAssignmentResponse reassignCustomer(
            @PathVariable(name = "assignmentId")
            String assignmentId,
            @RequestBody ReassignCustomerRequest request) {

        return customerAssignmentService.reassignCustomer(
                assignmentId,
                request);
    }
}
