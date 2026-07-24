package com.example.termproject.service;

import java.util.List;
import java.util.Locale;
import java.util.Set;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.SalesOpportunityItemResponse;
import com.example.termproject.dto.UpdateSalesOpportunityStageRequest;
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

    @Transactional
    public SalesOpportunityItemResponse updateStage(
            String opportunityId,
            UpdateSalesOpportunityStageRequest request) {

        if (request == null) {
            throw badRequest("request body is required");
        }

        String normalizedOpportunityId =
                normalizeRequiredId(opportunityId, "opportunityId");
        String normalizedSalespersonId =
                normalizeRequiredSalespersonId(request.salespersonId());
        String normalizedStage = normalizeEditableStage(request.stage());

        SalesOpportunityItemResponse opportunity =
                salesOpportunityRepository
                        .findByIdAndSalespersonId(
                                normalizedOpportunityId,
                                normalizedSalespersonId)
                        .orElseThrow(() -> new ResponseStatusException(
                                HttpStatus.NOT_FOUND,
                                "找不到此業務負責的銷售商機"));

        if (!"open".equalsIgnoreCase(opportunity.status())) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "只有進行中的商機可以修改銷售階段");
        }

        int updatedRows = salesOpportunityRepository.updateStage(
                normalizedOpportunityId,
                normalizedSalespersonId,
                normalizedStage);
        if (updatedRows != 1) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "商機狀態已變更，請重新整理後再試");
        }

        return salesOpportunityRepository
                .findByIdAndSalespersonId(
                        normalizedOpportunityId,
                        normalizedSalespersonId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "更新後無法取得銷售商機"));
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

    private String normalizeRequiredId(String value, String fieldName) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            throw badRequest(fieldName + " is required");
        }
        return normalized;
    }

    private String normalizeRequiredSalespersonId(String value) {
        String normalized = normalizeRequiredId(value, "salespersonId")
                .toUpperCase(Locale.ROOT);
        if (!normalized.matches("^S\\d{3}$")) {
            throw badRequest("salespersonId must match ^S\\d{3}$");
        }
        return normalized;
    }

    private String normalizeEditableStage(String value) {
        String normalized = normalizeRequiredId(value, "stage");
        if (!VALID_STAGES.contains(normalized)) {
            throw badRequest("stage is not a valid sales stage code");
        }
        if ("dealCompleted".equals(normalized)) {
            throw badRequest("交易已完成必須由正式訂單流程更新");
        }
        return normalized;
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
