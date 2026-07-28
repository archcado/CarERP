package com.example.termproject.service;

import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.Set;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.EligibleOrderResponse;
import com.example.termproject.dto.LinkOpportunityOrderRequest;
import com.example.termproject.dto.OpportunityOrderLinkResponse;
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

    private static final Set<String> SALESPERSON_EDITABLE_STAGES = Set.of(
            "assignedCustomer",
            "requirementConfirmed",
            "storeExperienceCompleted",
            "quotationSent");

    /**
     * 業務人員只能把商機推進到緊接的下一階段。
     * quotationSent 之後由合約同步流程接手。
     */
    private static final Map<String, String> SALESPERSON_NEXT_STAGE = Map.of(
            "assignedCustomer", "requirementConfirmed",
            "requirementConfirmed", "storeExperienceCompleted",
            "storeExperienceCompleted", "quotationSent");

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

    /**
     * 讀取商機前同步已完成雙方簽署的銷售合約。
     *
     * <p>文件模組不需修改；業務模組透過橋接表與 documents 的簽名欄位，
     * 將 quotationSent 自動推進為 contractSigned。</p>
     */
    @Transactional
    public List<SalesOpportunityItemResponse> getOpportunities(
            String salespersonId,
            String stage,
            String status,
            String from,
            String to) {

        SalesDateRange range = SalesDateRange.optional(from, to);
        String normalizedSalespersonId =
                normalizeOptionalSalespersonId(salespersonId);

        salesOpportunityRepository.syncFullySignedContracts(
                normalizedSalespersonId);

        return salesOpportunityRepository.findOpportunities(
                normalizedSalespersonId,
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
                normalizeRequiredOpportunityId(opportunityId);
        String normalizedSalespersonId =
                normalizeRequiredSalespersonId(request.salespersonId());
        String normalizedStage = normalizeEditableStage(request.stage());

        SalesOpportunityItemResponse opportunity =
                requireOpportunity(
                        normalizedOpportunityId,
                        normalizedSalespersonId);

        if (!"open".equalsIgnoreCase(opportunity.status())) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "只有進行中的商機可以修改銷售階段");
        }

        String currentStage = opportunity.stage();
        if (normalizedStage.equals(currentStage)) {
            return opportunity;
        }

        String expectedNextStage = SALESPERSON_NEXT_STAGE.get(currentStage);
        if (expectedNextStage == null) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "目前階段不可由業務人員繼續推進");
        }
        if (!expectedNextStage.equals(normalizedStage)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "銷售階段只能依序推進至下一階段，不可跳級或倒退");
        }

        int updatedRows = salesOpportunityRepository.updateStage(
                normalizedOpportunityId,
                normalizedSalespersonId,
                currentStage,
                normalizedStage);
        if (updatedRows != 1) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "商機狀態已變更，請重新整理後再試");
        }

        return requireOpportunity(
                normalizedOpportunityId,
                normalizedSalespersonId);
    }

    @Transactional
    public SalesOpportunityItemResponse advanceAssignedCustomer(
            String customerId,
            UpdateSalesOpportunityStageRequest request) {

        if (request == null) {
            throw badRequest("request body is required");
        }

        String normalizedCustomerId =
                normalizeRequiredId(customerId, "customerId").toUpperCase(Locale.ROOT);
        if (!normalizedCustomerId.matches("^CUS\\d{3}$")) {
            throw badRequest("customerId must match ^CUS\\d{3}$");
        }
        String normalizedSalespersonId =
                normalizeRequiredSalespersonId(request.salespersonId());
        String normalizedStage = normalizeEditableStage(request.stage());
        if (!"requirementConfirmed".equals(normalizedStage)) {
            throw badRequest("已分配客戶第一次只能推進至需求已確認");
        }

        Optional<SalesOpportunityItemResponse> existing =
                salesOpportunityRepository.findOpenByCustomerAndSalesperson(
                        normalizedCustomerId,
                        normalizedSalespersonId);
        if (existing.isPresent()) {
            return updateStage(existing.get().opportunityId(), request);
        }

        int insertedRows = salesOpportunityRepository.insertForAssignedCustomer(
                normalizedCustomerId,
                normalizedSalespersonId,
                normalizedStage);
        if (insertedRows != 1) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "客戶尚未分配給目前業務，請重新整理後再試");
        }

        return salesOpportunityRepository
                .findOpenByCustomerAndSalesperson(
                        normalizedCustomerId,
                        normalizedSalespersonId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.CONFLICT,
                        "銷售階段建立失敗，請重新整理後再試"));
    }

    public List<EligibleOrderResponse> getEligibleOrders(
            String opportunityId,
            String salespersonId) {

        String normalizedOpportunityId =
                normalizeRequiredOpportunityId(opportunityId);
        String normalizedSalespersonId =
                normalizeRequiredSalespersonId(salespersonId);

        SalesOpportunityItemResponse opportunity = requireOpportunity(
                normalizedOpportunityId,
                normalizedSalespersonId);
        validateOrderLinkableOpportunity(opportunity);

        return salesOpportunityRepository.findEligibleOrders(
                normalizedOpportunityId,
                normalizedSalespersonId);
    }

    public Optional<OpportunityOrderLinkResponse> getOrderLink(
            String opportunityId,
            String salespersonId) {

        String normalizedOpportunityId =
                normalizeRequiredOpportunityId(opportunityId);
        String normalizedSalespersonId =
                normalizeRequiredSalespersonId(salespersonId);

        requireOpportunity(
                normalizedOpportunityId,
                normalizedSalespersonId);

        return salesOpportunityRepository.findOrderLink(
                normalizedOpportunityId,
                normalizedSalespersonId);
    }

    @Transactional
    public OpportunityOrderLinkResponse linkOrder(
            String opportunityId,
            LinkOpportunityOrderRequest request,
            String linkedByEmployeeId) {

        if (request == null) {
            throw badRequest("request body is required");
        }

        String normalizedOpportunityId =
                normalizeRequiredOpportunityId(opportunityId);
        String normalizedSalespersonId =
                normalizeRequiredSalespersonId(request.salespersonId());
        String normalizedOrderId = normalizeRequiredOrderId(request.orderId());
        String normalizedEmployeeId =
                normalizeRequiredEmployeeId(linkedByEmployeeId);

        SalesOpportunityItemResponse opportunity = requireOpportunity(
                normalizedOpportunityId,
                normalizedSalespersonId);
        validateOrderLinkableOpportunity(opportunity);

        EligibleOrderResponse eligibleOrder = salesOpportunityRepository
                .findEligibleOrder(
                        normalizedOpportunityId,
                        normalizedSalespersonId,
                        normalizedOrderId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.CONFLICT,
                        "此訂單不符合商機綁定條件，請確認客戶、負責業務、訂單狀態與既有關聯"));

        try {
            int insertedRows = salesOpportunityRepository.insertOrderLink(
                    normalizedOpportunityId,
                    eligibleOrder.orderId(),
                    normalizedEmployeeId);
            if (insertedRows != 1) {
                throw new ResponseStatusException(
                        HttpStatus.CONFLICT,
                        "訂單關聯建立失敗，請重新整理後再試");
            }
        } catch (DataIntegrityViolationException ex) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "此商機或訂單已建立其他關聯",
                    ex);
        }

        // 若被綁定的訂單已經有完成雙方簽署的文件，立即同步階段。
        salesOpportunityRepository.syncFullySignedContract(
                normalizedOpportunityId);

        return salesOpportunityRepository.findOrderLink(
                        normalizedOpportunityId,
                        normalizedSalespersonId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.CONFLICT,
                        "關聯已建立，但無法讀取關聯結果"));
    }

    private SalesOpportunityItemResponse requireOpportunity(
            String opportunityId,
            String salespersonId) {

        return salesOpportunityRepository
                .findByIdAndSalespersonId(opportunityId, salespersonId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "找不到此業務負責的銷售商機"));
    }

    private void validateOrderLinkableOpportunity(
            SalesOpportunityItemResponse opportunity) {

        if (!"open".equalsIgnoreCase(opportunity.status())) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "已關閉的銷售商機不可綁定訂單");
        }

        if (!"quotationSent".equals(opportunity.stage())) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "只有報價已送出的銷售商機可以綁定訂單");
        }
    }

    private String normalizeOptionalSalespersonId(String value) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            return null;
        }

        return validateSalespersonId(normalized);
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

    private String normalizeRequiredOpportunityId(String value) {
        String normalized = normalizeRequiredId(value, "opportunityId")
                .toUpperCase(Locale.ROOT);
        if (!normalized.matches("^OPP\\d{3}$")) {
            throw badRequest("opportunityId must match ^OPP\\d{3}$");
        }
        return normalized;
    }

    private String normalizeRequiredOrderId(String value) {
        String normalized = normalizeRequiredId(value, "orderId")
                .toUpperCase(Locale.ROOT);
        if (!normalized.matches("^ORD\\d{3}$")) {
            throw badRequest("orderId must match ^ORD\\d{3}$");
        }
        return normalized;
    }

    private String normalizeRequiredEmployeeId(String value) {
        String normalized = normalizeRequiredId(value, "employeeId")
                .toUpperCase(Locale.ROOT);
        if (!normalized.matches("^EMP\\d{3}$")) {
            throw badRequest("employeeId must match ^EMP\\d{3}$");
        }
        return normalized;
    }

    private String normalizeRequiredSalespersonId(String value) {
        return validateSalespersonId(
                normalizeRequiredId(value, "salespersonId"));
    }

    private String validateSalespersonId(String value) {
        String upper = value.toUpperCase(Locale.ROOT);
        if (!upper.matches("^S\\d{3}$")) {
            throw badRequest("salespersonId must match ^S\\d{3}$");
        }
        return upper;
    }

    private String normalizeEditableStage(String value) {
        String normalized = normalizeRequiredId(value, "stage");
        if (!VALID_STAGES.contains(normalized)) {
            throw badRequest("stage is not a valid sales stage code");
        }
        if (!SALESPERSON_EDITABLE_STAGES.contains(normalized)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "合約已簽署與交易已完成由系統流程更新，業務不可直接修改");
        }
        return normalized;
    }

    private String normalizeRequiredId(String value, String fieldName) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            throw badRequest(fieldName + " is required");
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
