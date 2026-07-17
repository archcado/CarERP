package com.example.termproject.service;

import java.util.List;
import java.util.Locale;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.ProcurementResponse;
import com.example.termproject.repo.ProcurementQueryRepository;

@Service
@Transactional(readOnly = true)
public class ProcurementQueryService {

    private final ProcurementQueryRepository procurementQueryRepository;

    public ProcurementQueryService(ProcurementQueryRepository procurementQueryRepository) {
        this.procurementQueryRepository = procurementQueryRepository;
    }

    public List<ProcurementResponse> getProcurements() {
        return procurementQueryRepository.findAll();
    }

    public ProcurementResponse getProcurementById(String procurementId) {
        String normalized = normalizeProcurementId(procurementId);

        return procurementQueryRepository.findByProcurementId(normalized)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Procurement not found: " + normalized));
    }

    private String normalizeProcurementId(String procurementId) {
        if (procurementId == null || procurementId.trim().isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "procurementId is required");
        }

        String normalized = procurementId.trim().toUpperCase(Locale.ROOT);
        if (!normalized.matches("^PUR\\d{9}$")) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "procurementId must match ^PUR\\d{9}$");
        }

        return normalized;
    }
}

