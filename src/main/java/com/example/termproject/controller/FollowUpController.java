package com.example.termproject.controller;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.CompleteFollowUpRequest;
import com.example.termproject.dto.CreateFollowUpRequest;
import com.example.termproject.dto.FollowUpListResponse;
import com.example.termproject.dto.FollowUpResponse;
import com.example.termproject.dto.UpdateFollowUpRequest;
import com.example.termproject.service.FollowUpService;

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

    public FollowUpController(FollowUpService followUpService) {
        this.followUpService = followUpService;
    }

    @GetMapping
    public FollowUpListResponse getFollowUps(
            @PathVariable String salespersonId) {

        return followUpService.getFollowUps(salespersonId);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public FollowUpResponse createFollowUp(
            @PathVariable String salespersonId,
            @RequestBody CreateFollowUpRequest request) {

        return followUpService.create(salespersonId, request);
    }

    @PutMapping("/{followUpId}")
    public FollowUpResponse updateFollowUp(
            @PathVariable String salespersonId,
            @PathVariable String followUpId,
            @RequestBody UpdateFollowUpRequest request) {

        return followUpService.update(
                salespersonId,
                followUpId,
                request);
    }

    @PatchMapping("/{followUpId}/complete")
    public FollowUpResponse completeFollowUp(
            @PathVariable String salespersonId,
            @PathVariable String followUpId,
            @RequestBody CompleteFollowUpRequest request) {

        return followUpService.complete(
                salespersonId,
                followUpId,
                request);
    }

    @PatchMapping("/{followUpId}/cancel")
    public FollowUpResponse cancelFollowUp(
            @PathVariable String salespersonId,
            @PathVariable String followUpId) {

        return followUpService.cancel(
                salespersonId,
                followUpId);
    }
}
