package com.example.termproject.dto;

public record ReassignCustomerRequest(
        String newSalespersonId,
        String reason) {
}
