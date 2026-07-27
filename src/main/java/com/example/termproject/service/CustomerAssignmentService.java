package com.example.termproject.service;

import java.util.List;
import java.util.Locale;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.CreateCustomerAssignmentRequest;
import com.example.termproject.dto.CustomerAssignmentResponse;
import com.example.termproject.dto.CustomerAssignmentSummaryResponse;
import com.example.termproject.dto.ReassignCustomerRequest;
import com.example.termproject.dto.UnassignedCustomerResponse;
import com.example.termproject.repo.CustomerAssignmentRepository;

@Service
@Transactional(readOnly = true)
public class CustomerAssignmentService {

    private static final int NOTE_MAX_LENGTH = 500;

    private final CustomerAssignmentRepository customerAssignmentRepository;

    public CustomerAssignmentService(
            CustomerAssignmentRepository customerAssignmentRepository) {
        this.customerAssignmentRepository = customerAssignmentRepository;
    }

    public List<UnassignedCustomerResponse> getUnassignedCustomers() {
        return customerAssignmentRepository.findUnassignedCustomers();
    }

    public CustomerAssignmentSummaryResponse getSummary() {
        return customerAssignmentRepository.getSummary();
    }

    public List<CustomerAssignmentResponse> getAssignments(
            String salespersonId,
            String customerId) {
        return customerAssignmentRepository.findAssignments(
                normalizeOptionalId(salespersonId),
                normalizeOptionalId(customerId));
    }

    @Transactional
    public CustomerAssignmentResponse createAssignment(
            CreateCustomerAssignmentRequest request) {
        if (request == null) {
            throw badRequest("Request body is required");
        }

        String customerId = normalizeRequiredId(request.customerId(), "customerId");
        String salespersonId = normalizeRequiredId(request.salespersonId(), "salespersonId");
        String source = normalizeSource(request.assignmentSource());
        String note = normalizeOptionalText(request.note(), "note", NOTE_MAX_LENGTH);

        validateCustomer(customerId);
        validateSalesperson(salespersonId);
        validateSource(source);

        customerAssignmentRepository.findCurrentByCustomerId(customerId)
                .ifPresent(existing -> {
                    if (existing.salespersonId().equals(salespersonId)) {
                        throw conflict("Customer is already assigned to this salesperson");
                    }
                    throw conflict("Customer already has a current assignment");
                });

        try {
            String assignmentId = customerAssignmentRepository.insert(
                    customerId, salespersonId, source, note);
            synchronizeAssignedCustomer(customerId, salespersonId);
            return findAssignment(assignmentId);
        } catch (DataIntegrityViolationException ex) {
            throw conflict("Assignment could not be created because the data changed concurrently");
        }
    }

    @Transactional
    public CustomerAssignmentResponse reassignCustomer(
            String assignmentId,
            ReassignCustomerRequest request) {
        String normalizedAssignmentId = normalizeRequiredId(assignmentId, "assignmentId");
        if (request == null) {
            throw badRequest("Request body is required");
        }

        CustomerAssignmentResponse current = findAssignment(normalizedAssignmentId);
        if (!Boolean.TRUE.equals(current.current())) {
            throw conflict("Only a current assignment can be reassigned");
        }

        String newSalespersonId = normalizeRequiredId(
                request.newSalespersonId(), "newSalespersonId");
        String reason = normalizeOptionalText(request.reason(), "reason", NOTE_MAX_LENGTH);

        if (current.salespersonId().equals(newSalespersonId)) {
            throw conflict("Customer is already assigned to the target salesperson");
        }
        validateSalesperson(newSalespersonId);

        int endedRows = customerAssignmentRepository.endCurrentAssignment(
                normalizedAssignmentId, reason);
        if (endedRows == 0) {
            throw conflict("Assignment is no longer current");
        }

        try {
            String reassignmentSource = resolveDefaultAssignmentSourceCode();
            String newAssignmentId = customerAssignmentRepository.insert(
                    current.customerId(), newSalespersonId, reassignmentSource,
                    reason == null ? "重新分配" : "重新分配：" + reason);
            synchronizeAssignedCustomer(current.customerId(), newSalespersonId);
            return findAssignment(newAssignmentId);
        } catch (DataIntegrityViolationException ex) {
            throw conflict("Reassignment could not be completed because the data changed concurrently");
        }
    }

    private void synchronizeAssignedCustomer(
            String customerId,
            String salespersonId) {
        int updatedCustomers = customerAssignmentRepository.updateCustomerAssignee(
                customerId,
                salespersonId);
        if (updatedCustomers != 1) {
            throw conflict("Customer assignment could not be synchronized");
        }
    }

    private CustomerAssignmentResponse findAssignment(String assignmentId) {
        return customerAssignmentRepository.findById(assignmentId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Assignment not found: " + assignmentId));
    }

    private void validateCustomer(String customerId) {
        if (!customerAssignmentRepository.customerExists(customerId)) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND, "Customer not found: " + customerId);
        }
    }

    private void validateSalesperson(String salespersonId) {
        if (!customerAssignmentRepository.salespersonAcceptsAssignments(salespersonId)) {
            throw conflict("Salesperson does not exist, is inactive, or is not accepting assignments");
        }
    }

    private void validateSource(String source) {
        if (!customerAssignmentRepository.assignmentSourceExists(source)) {
            throw badRequest("Unknown or inactive assignmentSource: " + source);
        }
    }

    private String normalizeSource(String source) {
        if (source == null || source.trim().isEmpty()) {
            return resolveDefaultAssignmentSourceCode();
        }
        return source.trim();
    }

    private String resolveDefaultAssignmentSourceCode() {
        return customerAssignmentRepository.findDefaultAssignmentSourceCode()
                .orElseThrow(() -> conflict("No assignment source is configured"));
    }

    private String normalizeRequiredId(String value, String field) {
        if (value == null || value.trim().isEmpty()) {
            throw badRequest(field + " is required");
        }
        return value.trim().toUpperCase(Locale.ROOT);
    }

    private String normalizeOptionalId(String value) {
        return value == null || value.trim().isEmpty()
                ? null
                : value.trim().toUpperCase(Locale.ROOT);
    }

    private String normalizeOptionalText(String value, String field, int maxLength) {
        if (value == null || value.trim().isEmpty()) {
            return null;
        }
        String normalized = value.trim();
        if (normalized.length() > maxLength) {
            throw badRequest(field + " must not exceed " + maxLength + " characters");
        }
        return normalized;
    }

    private ResponseStatusException badRequest(String reason) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, reason);
    }

    private ResponseStatusException conflict(String reason) {
        return new ResponseStatusException(HttpStatus.CONFLICT, reason);
    }
}
