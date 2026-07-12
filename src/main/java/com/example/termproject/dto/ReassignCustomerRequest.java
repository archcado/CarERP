package com.example.termproject.dto;

public record ReassignCustomerRequest(
        String targetSalespersonId,
        String reason) {
}
