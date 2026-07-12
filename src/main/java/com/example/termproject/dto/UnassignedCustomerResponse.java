package com.example.termproject.dto;

import java.time.LocalDateTime;

public record UnassignedCustomerResponse(
        String customerId,
        String name,
        String phone,
        String customerSource,
        String preferredBrand,
        String preferredModel,
        LocalDateTime createdAt) {
}
