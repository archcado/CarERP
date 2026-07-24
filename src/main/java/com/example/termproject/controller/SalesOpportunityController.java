package com.example.termproject.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.AuthPrincipal;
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

        assertSalespersonScope(request, authentication);

        return salesOpportunityService.updateStage(opportunityId, request);
    }

    private void assertSalespersonScope(
            UpdateSalesOpportunityStageRequest request,
            Authentication authentication) {

        if (request == null || authentication == null
                || !(authentication.getPrincipal() instanceof AuthPrincipal principal)) {
            throw new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "請先登入後再操作");
        }
        if (!"SALES".equalsIgnoreCase(principal.roleCode())) {
            return;
        }

        String ownSalespersonId = salesProfileService
                .getSalespersonId(principal.employeeId());
        if (request.salespersonId() == null
                || !ownSalespersonId.equalsIgnoreCase(request.salespersonId())) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "不可修改其他業務的銷售商機");
        }
    }
}
