package com.example.termproject.controller;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.AuthPrincipal;
import com.example.termproject.dto.CompleteFollowUpRequest;
import com.example.termproject.dto.CreateFollowUpRequest;
import com.example.termproject.dto.FollowUpListResponse;
import com.example.termproject.dto.FollowUpResponse;
import com.example.termproject.dto.UpdateFollowUpRequest;
import com.example.termproject.service.FollowUpService;
import com.example.termproject.service.SalesProfileService;

/**
 * 業務客戶追蹤排程 API。
 *
 * <p>所有寫入端點都包含 salespersonId，確保追蹤紀錄只能在其
 * 所屬業務範圍內修改。</p>
 */
@RestController
@RequestMapping(
        "/api/sales/salespersons/{salespersonId}/follow-ups")
public class FollowUpController {

    private final FollowUpService followUpService;
    private final SalesProfileService salesProfileService;

    public FollowUpController(
            FollowUpService followUpService,
            SalesProfileService salesProfileService) {
        this.followUpService = followUpService;
        this.salesProfileService = salesProfileService;
    }

    @GetMapping
    public FollowUpListResponse getFollowUps(
            @PathVariable String salespersonId,
            @RequestParam(required = false) String from,
            @RequestParam(required = false) String to,
            @RequestParam(required = false) String status,
            Authentication authentication) {

        assertSalespersonScope(salespersonId, authentication);

        return followUpService.getFollowUps(
                salespersonId,
                from,
                to,
                status);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public FollowUpResponse createFollowUp(
            @PathVariable String salespersonId,
            @RequestBody CreateFollowUpRequest request,
            Authentication authentication) {

        assertSalespersonScope(salespersonId, authentication);

        return followUpService.create(salespersonId, request);
    }

    @PutMapping("/{followUpId}")
    public FollowUpResponse updateFollowUp(
            @PathVariable String salespersonId,
            @PathVariable String followUpId,
            @RequestBody UpdateFollowUpRequest request,
            Authentication authentication) {

        assertSalespersonScope(salespersonId, authentication);

        return followUpService.update(
                salespersonId,
                followUpId,
                request);
    }

    @PatchMapping("/{followUpId}/complete")
    public FollowUpResponse completeFollowUp(
            @PathVariable String salespersonId,
            @PathVariable String followUpId,
            @RequestBody CompleteFollowUpRequest request,
            Authentication authentication) {

        assertSalespersonScope(salespersonId, authentication);

        return followUpService.complete(
                salespersonId,
                followUpId,
                request);
    }

    @PatchMapping("/{followUpId}/cancel")
    public FollowUpResponse cancelFollowUp(
            @PathVariable String salespersonId,
            @PathVariable String followUpId,
            Authentication authentication) {

        assertSalespersonScope(salespersonId, authentication);

        return followUpService.cancel(
                salespersonId,
                followUpId);
    }

    private void assertSalespersonScope(
            String salespersonId,
            Authentication authentication) {

        AuthPrincipal principal = (AuthPrincipal) authentication.getPrincipal();
        if (!"SALES".equalsIgnoreCase(principal.roleCode())) {
            return;
        }

        String ownSalespersonId = salesProfileService
                .getSalespersonId(principal.employeeId());
        if (!ownSalespersonId.equalsIgnoreCase(salespersonId)) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "不可操作其他業務的追蹤資料");
        }
    }
}
