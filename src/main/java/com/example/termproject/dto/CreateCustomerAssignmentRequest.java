package com.example.termproject.dto;

public record CreateCustomerAssignmentRequest(
        String customerId,
        String salespersonId,
        String assignmentSource,
        String note) {
}
