package com.example.termproject.dto;

public record CustomerAssignmentSummaryResponse(
        long totalCustomers,
        long assignedCustomers,
        long unassignedCustomers) {

    public CustomerAssignmentSummaryResponse {
        if (totalCustomers < 0 || assignedCustomers < 0 || unassignedCustomers < 0) {
            throw new IllegalArgumentException("Customer assignment summary counts must not be negative");
        }
        if (totalCustomers != assignedCustomers + unassignedCustomers) {
            throw new IllegalArgumentException(
                    "Customer assignment summary is inconsistent: totalCustomers must equal assignedCustomers + unassignedCustomers");
        }
    }
}
