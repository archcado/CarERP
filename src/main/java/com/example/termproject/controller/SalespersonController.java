package com.example.termproject.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.AssignmentStatusRequest;
import com.example.termproject.dto.CreateSalespersonRequest;
import com.example.termproject.dto.SalespersonDetailResponse;
import com.example.termproject.dto.SalespersonListResponse;
import com.example.termproject.dto.UpdateSalespersonRequest;
import com.example.termproject.service.SalespersonService;

@RestController
@RequestMapping("/api/sales/salespersons")
@PreAuthorize("hasRole('ADMIN')")
public class SalespersonController {

    private final SalespersonService salespersonService;

    public SalespersonController(
            SalespersonService salespersonService) {

        this.salespersonService = salespersonService;
    }

    @GetMapping
    public List<SalespersonListResponse> getSalespersons() {
        return salespersonService.getSalespersonList();
    }

    @GetMapping("/{salespersonId}")
    public SalespersonDetailResponse getSalespersonDetail(
            @PathVariable String salespersonId) {

        return salespersonService
                .getSalespersonDetail(salespersonId);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public SalespersonDetailResponse createSalesperson(
            @RequestBody CreateSalespersonRequest request) {

        return salespersonService.createSalesperson(request);
    }

    @PutMapping("/{salespersonId}")
    public SalespersonDetailResponse updateSalesperson(
            @PathVariable String salespersonId,
            @RequestBody UpdateSalespersonRequest request) {

        return salespersonService.updateSalesperson(
                salespersonId,
                request);
    }

    @PatchMapping("/{salespersonId}/assignment-status")
    public SalespersonDetailResponse updateAssignmentStatus(
            @PathVariable String salespersonId,
            @RequestBody AssignmentStatusRequest request) {

        return salespersonService.updateAssignmentStatus(
                salespersonId,
                request);
    }
}
