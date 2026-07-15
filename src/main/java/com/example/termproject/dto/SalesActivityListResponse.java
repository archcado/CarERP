package com.example.termproject.dto;

import java.util.List;

public record SalesActivityListResponse(
        List<SalesActivityItemResponse> items,
        int page,
        int size,
        long totalElements,
        int totalPages) {
}
