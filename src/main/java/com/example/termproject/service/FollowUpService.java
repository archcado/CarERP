package com.example.termproject.service;

import java.util.List;
import java.util.Locale;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.CompleteFollowUpRequest;
import com.example.termproject.dto.CreateFollowUpRequest;
import com.example.termproject.dto.FollowUpListResponse;
import com.example.termproject.dto.FollowUpResponse;
import com.example.termproject.dto.UpdateFollowUpRequest;
import com.example.termproject.repo.FollowUpRepository;
import com.example.termproject.repo.FollowUpRepository.OpportunityStageSnapshot;

@Service
public class FollowUpService {

    private static final int PURPOSE_MAX_LENGTH = 100;
    private static final int NOTE_MAX_LENGTH = 300;
    private static final int RESULT_MAX_LENGTH = 50;
    private static final int SUMMARY_MAX_LENGTH = 300;

    private final FollowUpRepository followUpRepository;

    public FollowUpService(FollowUpRepository followUpRepository) {
        this.followUpRepository = followUpRepository;
    }

    @Transactional(readOnly = true)
    public FollowUpListResponse getFollowUps(String salespersonId) {
        return getFollowUps(salespersonId, null, null, null);
    }

    @Transactional(readOnly = true)
    public FollowUpListResponse getFollowUps(
            String salespersonId,
            String from,
            String to,
            String status) {
        String normalizedSalespersonId =
                normalizeId(salespersonId, "salespersonId");
        SalesDateRange range = SalesDateRange.optional(from, to);
        String normalizedStatus = normalizeFollowUpStatus(status);

        ensureSalespersonExists(normalizedSalespersonId);

        List<FollowUpResponse> followUps =
                followUpRepository.findBySalespersonId(
                        normalizedSalespersonId,
                        range == null ? null : range.fromDateTime(),
                        range == null ? null : range.toExclusiveDateTime(),
                        normalizedStatus);

        return new FollowUpListResponse(
                followUps,
                range == null ? null : range.from().toString(),
                range == null ? null : range.toExclusive().toString(),
                normalizedStatus,
                followUps.size());
    }

    static String normalizeFollowUpStatus(String status) {
        if (status == null || status.isBlank()) return null;
        String normalized = status.trim().toLowerCase(Locale.ROOT);
        if (!List.of("scheduled", "completed", "cancelled")
                .contains(normalized)) {
            throw badRequest(
                    "status must be scheduled, completed, or cancelled");
        }
        return normalized;
    }

    @Transactional
    public FollowUpResponse create(
            String salespersonId,
            CreateFollowUpRequest request) {

        String normalizedSalespersonId =
                normalizeId(salespersonId, "salespersonId");

        ensureRequestPresent(request);
        ensureSalespersonExists(normalizedSalespersonId);

        String customerId =
                normalizeId(request.customerId(), "customerId");
        String opportunityId =
                normalizeNullableId(request.opportunityId());
        String followUpType =
                normalizeCode(request.followUpType(), "followUpType");
        String purpose =
                requireText(request.purpose(), "purpose", PURPOSE_MAX_LENGTH);
        String priority =
                normalizeCode(request.priority(), "priority");
        String note =
                optionalText(request.note(), "note", NOTE_MAX_LENGTH);

        if (request.scheduledAt() == null) {
            throw badRequest("scheduledAt is required");
        }

        ensureAssignmentExists(customerId, normalizedSalespersonId);
        ensureOpportunityValid(
                opportunityId,
                customerId,
                normalizedSalespersonId);
        ensureDictionaryCodes(followUpType, priority);

        if (followUpRepository.hasAnotherScheduledFollowUp(
                customerId,
                normalizedSalespersonId,
                null)) {

            throw conflict(
                    "This customer already has a scheduled follow-up "
                            + "for salesperson "
                            + normalizedSalespersonId);
        }

        String followUpId = followUpRepository.create(
                normalizedSalespersonId,
                request,
                customerId,
                opportunityId,
                followUpType,
                purpose,
                priority,
                note);

        return getRequiredFollowUp(
                followUpId,
                normalizedSalespersonId);
    }

    @Transactional
    public FollowUpResponse update(
            String salespersonId,
            String followUpId,
            UpdateFollowUpRequest request) {

        String normalizedSalespersonId =
                normalizeId(salespersonId, "salespersonId");
        String normalizedFollowUpId =
                normalizeId(followUpId, "followUpId");

        ensureRequestPresent(request);
        ensureSalespersonExists(normalizedSalespersonId);

        FollowUpResponse existing = getRequiredFollowUp(
                normalizedFollowUpId,
                normalizedSalespersonId);

        ensureScheduled(existing);

        if (request.scheduledAt() == null) {
            throw badRequest("scheduledAt is required");
        }

        String followUpType =
                normalizeCode(request.followUpType(), "followUpType");
        String purpose =
                requireText(request.purpose(), "purpose", PURPOSE_MAX_LENGTH);
        String priority =
                normalizeCode(request.priority(), "priority");
        String note =
                optionalText(request.note(), "note", NOTE_MAX_LENGTH);

        ensureDictionaryCodes(followUpType, priority);

        if (followUpRepository.hasAnotherScheduledFollowUp(
                existing.customerId(),
                normalizedSalespersonId,
                normalizedFollowUpId)) {

            throw conflict(
                    "This customer already has another scheduled follow-up");
        }

        int updatedRows = followUpRepository.updateScheduled(
                normalizedSalespersonId,
                normalizedFollowUpId,
                request,
                followUpType,
                purpose,
                priority,
                note);

        ensureStateTransitionSucceeded(updatedRows);

        return getRequiredFollowUp(
                normalizedFollowUpId,
                normalizedSalespersonId);
    }

    @Transactional
    public FollowUpResponse complete(
            String salespersonId,
            String followUpId,
            CompleteFollowUpRequest request) {

        String normalizedSalespersonId =
                normalizeId(salespersonId, "salespersonId");
        String normalizedFollowUpId =
                normalizeId(followUpId, "followUpId");

        ensureRequestPresent(request);
        ensureSalespersonExists(normalizedSalespersonId);

        FollowUpResponse existing = getRequiredFollowUp(
                normalizedFollowUpId,
                normalizedSalespersonId);

        ensureScheduled(existing);

        String result =
                requireText(request.result(), "result", RESULT_MAX_LENGTH);
        String completionSummary =
                requireText(
                        request.completionSummary(),
                        "completionSummary",
                        SUMMARY_MAX_LENGTH);
        String note =
                optionalText(request.note(), "note", NOTE_MAX_LENGTH);
        String nextStageCode = mapResultToStageCode(result);

        if (nextStageCode != null) {
            advanceOpportunityStage(
                    existing,
                    normalizedSalespersonId,
                    nextStageCode);
        }

        int updatedRows = followUpRepository.complete(
                normalizedSalespersonId,
                normalizedFollowUpId,
                request,
                result,
                completionSummary,
                note);

        ensureStateTransitionSucceeded(updatedRows);

        followUpRepository.createActivityFromCompletedFollowUp(
                existing,
                result,
                completionSummary,
                note);

        return getRequiredFollowUp(
                normalizedFollowUpId,
                normalizedSalespersonId);
    }

    /**
     * 將工作台「聯絡結果」下拉選單的值映射為銷售階段。
     *
     * <p>未接聽、稍後回覆與客戶拒絕只記錄聯絡結果，不推進銷售漏斗。
     * 交易完成仍由正式訂單流程處理。</p>
     */
    static String mapResultToStageCode(String result) {
        return switch (result) {
            case "已聯絡" -> "requirementConfirmed";
            case "已安排到店" -> "storeExperienceCompleted";
            case "已送出報價" -> "quotationSent";
            default -> null;
        };
    }

    private void advanceOpportunityStage(
            FollowUpResponse followUp,
            String salespersonId,
            String nextStageCode) {

        if (followUp.opportunityId() == null) {
            throw badRequest(
                    "stageCode cannot be updated because this follow-up "
                            + "is not linked to a sales opportunity");
        }

        OpportunityStageSnapshot current = followUpRepository
                .findOpportunityStage(
                        followUp.opportunityId(),
                        followUp.customerId(),
                        salespersonId)
                .orElseThrow(() -> badRequest(
                        "The follow-up sales opportunity was not found "
                                + "in the current salesperson scope"));

        if (!"open".equalsIgnoreCase(current.statusCode())) {
            throw conflict(
                    "Only open sales opportunities can change stage; "
                            + "current status is "
                            + current.statusCode());
        }

        int nextSortOrder = followUpRepository
                .findActiveStageSortOrder(nextStageCode)
                .orElseThrow(() -> badRequest(
                        "Unknown or inactive stageCode: " + nextStageCode));

        // 聯絡結果只能推進漏斗。若客戶已在較後階段，仍可完成聯絡紀錄，
        // 但不會因較一般的聯絡結果而把銷售階段倒退。
        if (nextSortOrder <= current.sortOrder()) {
            return;
        }

        int updatedRows = followUpRepository.advanceOpportunityStage(
                followUp.opportunityId(),
                followUp.customerId(),
                salespersonId,
                current.stageCode(),
                nextStageCode);

        if (updatedRows != 1) {
            throw conflict(
                    "The sales opportunity stage changed before this "
                            + "request was completed");
        }
    }

    @Transactional
    public FollowUpResponse cancel(
            String salespersonId,
            String followUpId) {

        String normalizedSalespersonId =
                normalizeId(salespersonId, "salespersonId");
        String normalizedFollowUpId =
                normalizeId(followUpId, "followUpId");

        ensureSalespersonExists(normalizedSalespersonId);

        FollowUpResponse existing = getRequiredFollowUp(
                normalizedFollowUpId,
                normalizedSalespersonId);

        ensureScheduled(existing);

        int updatedRows = followUpRepository.cancel(
                normalizedSalespersonId,
                normalizedFollowUpId);

        ensureStateTransitionSucceeded(updatedRows);

        return getRequiredFollowUp(
                normalizedFollowUpId,
                normalizedSalespersonId);
    }

    private FollowUpResponse getRequiredFollowUp(
            String followUpId,
            String salespersonId) {

        return followUpRepository
                .findByIdAndSalespersonId(followUpId, salespersonId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Follow-up not found: " + followUpId));
    }

    private void ensureSalespersonExists(String salespersonId) {
        if (!followUpRepository.salespersonExists(salespersonId)) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Salesperson not found: " + salespersonId);
        }
    }

    private void ensureAssignmentExists(
            String customerId,
            String salespersonId) {

        if (!followUpRepository.hasCurrentAssignment(
                customerId,
                salespersonId)) {

            throw conflict(
                    "Customer "
                            + customerId
                            + " is not currently assigned to salesperson "
                            + salespersonId);
        }
    }

    private void ensureOpportunityValid(
            String opportunityId,
            String customerId,
            String salespersonId) {

        if (opportunityId == null) {
            return;
        }

        if (!followUpRepository.opportunityBelongsToCustomer(
                opportunityId,
                customerId,
                salespersonId)) {

            throw badRequest(
                    "opportunityId does not belong to the selected "
                            + "customer and salesperson");
        }
    }

    private void ensureDictionaryCodes(
            String followUpType,
            String priority) {

        if (!followUpRepository.activityTypeExists(followUpType)) {
            throw badRequest(
                    "Unknown or inactive followUpType: " + followUpType);
        }

        if (!followUpRepository.priorityExists(priority)) {
            throw badRequest(
                    "Unknown or inactive priority: " + priority);
        }
    }

    private void ensureScheduled(FollowUpResponse followUp) {
        if (!"scheduled".equals(followUp.status())) {
            throw conflict(
                    "Only scheduled follow-ups can be changed; "
                            + "current status is "
                            + followUp.status());
        }
    }

    private void ensureStateTransitionSucceeded(int updatedRows) {
        if (updatedRows != 1) {
            throw conflict(
                    "The follow-up state changed before this request "
                            + "was completed");
        }
    }

    private void ensureRequestPresent(Object request) {
        if (request == null) {
            throw badRequest("Request body is required");
        }
    }

    private String normalizeId(String value, String fieldName) {
        String normalized = requireText(value, fieldName, 30);
        return normalized.toUpperCase(Locale.ROOT);
    }

    private String normalizeNullableId(String value) {
        if (value == null || value.trim().isEmpty()) {
            return null;
        }

        return value.trim().toUpperCase(Locale.ROOT);
    }

    private String normalizeCode(String value, String fieldName) {
        return requireText(value, fieldName, 50);
    }

    private String requireText(
            String value,
            String fieldName,
            int maxLength) {

        if (value == null || value.trim().isEmpty()) {
            throw badRequest(fieldName + " is required");
        }

        String normalized = value.trim();

        if (normalized.length() > maxLength) {
            throw badRequest(
                    fieldName
                            + " must not exceed "
                            + maxLength
                            + " characters");
        }

        return normalized;
    }

    private String optionalText(
            String value,
            String fieldName,
            int maxLength) {

        if (value == null || value.trim().isEmpty()) {
            return null;
        }

        String normalized = value.trim();

        if (normalized.length() > maxLength) {
            throw badRequest(
                    fieldName
                            + " must not exceed "
                            + maxLength
                            + " characters");
        }

        return normalized;
    }

    private static ResponseStatusException badRequest(String message) {
        return new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                message);
    }

    private ResponseStatusException conflict(String message) {
        return new ResponseStatusException(
                HttpStatus.CONFLICT,
                message);
    }
}
