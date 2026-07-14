package com.example.termproject.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.SalesActivityListResponse;
import com.example.termproject.service.SalesActivityService;

@RestController
@RequestMapping("/api/sales")
public class SalesActivityController {

    private final SalesActivityService salesActivityService;

    public SalesActivityController(SalesActivityService salesActivityService) {
        this.salesActivityService = salesActivityService;
    }

    @GetMapping("/activities")
    public SalesActivityListResponse getActivities(
            @RequestParam(name = "salespersonId", required = false) String salespersonId,
            @RequestParam(name = "customerId", required = false) String customerId,
            @RequestParam(name = "from", required = false) String from,
            @RequestParam(name = "to", required = false) String to,
            @RequestParam(name = "activityType", required = false) String activityType,
            @RequestParam(name = "page", required = false) Integer page,
            @RequestParam(name = "size", required = false) Integer size) {

        return salesActivityService.getActivities(
                salespersonId,
                customerId,
                from,
                to,
                activityType,
                page,
                size);
    }
}
