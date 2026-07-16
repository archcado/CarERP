package com.example.termproject.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.ProcurementResponse;
import com.example.termproject.service.ProcurementQueryService;

@RestController
@RequestMapping("/api/procurements")
public class ProcurementApiController {

    private final ProcurementQueryService procurementQueryService;

    public ProcurementApiController(ProcurementQueryService procurementQueryService) {
        this.procurementQueryService = procurementQueryService;
    }

    @GetMapping
    public List<ProcurementResponse> getProcurements() {
        return procurementQueryService.getProcurements();
    }

    @GetMapping("/{procurementId}")
    public ProcurementResponse getProcurementById(
            @PathVariable String procurementId) {
        return procurementQueryService.getProcurementById(procurementId);
    }
}

