package com.example.termproject.service;

import java.util.List;
import java.util.Locale;
import java.util.Set;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.SalesOpportunityItemResponse;
import com.example.termproject.repo.SalesOpportunityRepository;

@Service
@Transactional(readOnly = true)
public class SalesOpportunityService {

    private static final Set<String> VALID_STAGES = Set.of(
            "assignedCustomer",
            "requirementConfirmed",
            "storeExperienceCompleted",
            "quotationSent",
            "contractSigned",
            "dealCompleted");

    private static final Set<String> VALID_STATUSES = Set.of(
            "open",
            "won",
            "lost",
            "cancelled");

    private final SalesOpportunityRepository salesOpportunityRepository;

    public SalesOpportunityService(
            SalesOpportunityRepository salesOpportunityRepository) {

        this.salesOpportunityRepository = salesOpportunityRepository;
    }

    public List<SalesOpportunityItemResponse> getOpportunities(
            String salespersonId,
            String stage,
            String status,
            String from,
            String to) {

        SalesDateRange range = SalesDateRange.optional(from, to);

        return salesOpportunityRepository.findOpportunities(
                normalizeOptionalSalespersonId(salespersonId),
                normalizeOptionalStage(stage),
                normalizeOptionalStatus(status),
                range == null ? null : range.fromDateTime(),
                range == null ? null : range.toExclusiveDateTime());
    }

    private String normalizeOptionalSalespersonId(String value) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            return null;
        }

        String upper = normalized.toUpperCase(Locale.ROOT);
        if (!upper.matches("^S\\d{3}$")) {
            throw badRequest("salespersonId must match ^S\\d{3}$");
        }
        return upper;
    }

    private String normalizeOptionalStage(String value) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            return null;
        }

        if (!VALID_STAGES.contains(normalized)) {
            throw badRequest("stage is not a valid sales stage code");
        }
        return normalized;
    }

    private String normalizeOptionalStatus(String value) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            return null;
        }

        String lower = normalized.toLowerCase(Locale.ROOT);
        if (!VALID_STATUSES.contains(lower)) {
            throw badRequest("status is not a valid opportunity status code");
        }
        return lower;
    }

    private String normalizeOptionalTrimmed(String value) {
        if (value == null) {
            return null;
        }

        String normalized = value.trim();
        return normalized.isEmpty() ? null : normalized;
    }

    private ResponseStatusException badRequest(String reason) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, reason);
    }
}
