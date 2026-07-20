package com.example.termproject.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.SalesOpportunityItemResponse;
import com.example.termproject.service.SalesOpportunityService;

@RestController
@RequestMapping("/api/sales/opportunities")
public class SalesOpportunityController {

    private final SalesOpportunityService salesOpportunityService;

    public SalesOpportunityController(
            SalesOpportunityService salesOpportunityService) {

        this.salesOpportunityService = salesOpportunityService;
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
}
