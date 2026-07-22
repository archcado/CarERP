package com.example.termproject.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.SalesPerformanceSummaryResponse;
import com.example.termproject.service.SalesPerformanceService;

@RestController
@RequestMapping("/api/sales")
public class SalesPerformanceController {

    private final SalesPerformanceService salesPerformanceService;

    public SalesPerformanceController(
            SalesPerformanceService salesPerformanceService) {

        this.salesPerformanceService = salesPerformanceService;
    }

    @GetMapping("/performance-summary")
    public SalesPerformanceSummaryResponse getPerformanceSummary(
            @RequestParam(name = "period", required = false) String period,
            @RequestParam(name = "from", required = false) String from,
            @RequestParam(name = "to", required = false) String to) {

        return salesPerformanceService.getPerformanceSummary(period, from, to);
    }
}
