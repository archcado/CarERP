package com.example.termproject.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.AuthPrincipal;
import com.example.termproject.dto.EligibleOrderResponse;
import com.example.termproject.dto.LinkOpportunityOrderRequest;
import com.example.termproject.dto.OpportunityOrderLinkResponse;
import com.example.termproject.dto.SalesOpportunityItemResponse;
import com.example.termproject.dto.UpdateSalesOpportunityStageRequest;
import com.example.termproject.service.SalesOpportunityService;
import com.example.termproject.service.SalesProfileService;

@RestController
@RequestMapping("/api/sales/opportunities")
public class SalesOpportunityController {

    private final SalesOpportunityService salesOpportunityService;
    private final SalesProfileService salesProfileService;

    public SalesOpportunityController(
            SalesOpportunityService salesOpportunityService,
            SalesProfileService salesProfileService) {

        this.salesOpportunityService = salesOpportunityService;
        this.salesProfileService = salesProfileService;
    }

    @GetMapping
    public List<SalesOpportunityItemResponse> getOpportunities(
            @RequestParam(name = "salespersonId", required = false)
            String salespersonId,
            @RequestParam(name = "stage", required = false)
            String stage,
            @RequestParam(name = "status", required = false)
            String status,
            @RequestParam(name = "from", required = false)
            String from,
            @RequestParam(name = "to", required = false)
            String to) {

        return salesOpportunityService.getOpportunities(
                salespersonId,
                stage,
                status,
                from,
                to);
    }

    @PatchMapping("/{opportunityId}/stage")
    public SalesOpportunityItemResponse updateOpportunityStage(
            @PathVariable String opportunityId,
            @RequestBody UpdateSalesOpportunityStageRequest request,
            Authentication authentication) {

        assertSalespersonScope(
                request == null ? null : request.salespersonId(),
                authentication);

        return salesOpportunityService.updateStage(opportunityId, request);
    }

    @PostMapping("/customers/{customerId}/stage")
    public ResponseEntity<SalesOpportunityItemResponse> advanceAssignedCustomer(
            @PathVariable String customerId,
            @RequestBody UpdateSalesOpportunityStageRequest request,
            Authentication authentication) {

        assertSalespersonScope(
                request == null ? null : request.salespersonId(),
                authentication);

        SalesOpportunityItemResponse opportunity =
                salesOpportunityService.advanceAssignedCustomer(customerId, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(opportunity);
    }

    @GetMapping("/{opportunityId}/eligible-orders")
    public List<EligibleOrderResponse> getEligibleOrders(
            @PathVariable String opportunityId,
            @RequestParam String salespersonId,
            Authentication authentication) {

        assertSalespersonScope(salespersonId, authentication);

        return salesOpportunityService.getEligibleOrders(
                opportunityId,
                salespersonId);
    }

    @GetMapping("/{opportunityId}/order-link")
    public ResponseEntity<OpportunityOrderLinkResponse> getOrderLink(
            @PathVariable String opportunityId,
            @RequestParam String salespersonId,
            Authentication authentication) {

        assertSalespersonScope(salespersonId, authentication);

        return salesOpportunityService
                .getOrderLink(opportunityId, salespersonId)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.noContent().build());
    }

    @PostMapping("/{opportunityId}/order-link")
    public ResponseEntity<OpportunityOrderLinkResponse> linkOrder(
            @PathVariable String opportunityId,
            @RequestBody LinkOpportunityOrderRequest request,
            Authentication authentication) {

        AuthPrincipal principal = requirePrincipal(authentication);
        assertSalespersonScope(
                request == null ? null : request.salespersonId(),
                authentication);

        OpportunityOrderLinkResponse linked =
                salesOpportunityService.linkOrder(
                        opportunityId,
                        request,
                        principal.employeeId());

        return ResponseEntity.status(HttpStatus.CREATED).body(linked);
    }

    private void assertSalespersonScope(
            String requestedSalespersonId,
            Authentication authentication) {

        AuthPrincipal principal = requirePrincipal(authentication);
        if (!"SALES".equalsIgnoreCase(principal.roleCode())) {
            return;
        }

        String ownSalespersonId = salesProfileService
                .getSalespersonId(principal.employeeId());
        if (requestedSalespersonId == null
                || !ownSalespersonId.equalsIgnoreCase(requestedSalespersonId)) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "不可操作其他業務的銷售商機");
        }
    }

    private AuthPrincipal requirePrincipal(Authentication authentication) {
        if (authentication == null
                || !(authentication.getPrincipal() instanceof AuthPrincipal principal)) {
            throw new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "請先登入後再操作");
        }
        return principal;
    }
}
