package com.example.termproject.service;

import java.util.List;
import java.util.Locale;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.SalespersonCustomerResponse;
import com.example.termproject.repo.SalesOpportunityRepository;
import com.example.termproject.repo.SalespersonCustomerRepository;
import com.example.termproject.repo.SalespersonRepo;

@Service
@Transactional(readOnly = true)
public class SalespersonCustomerService {

    private final SalespersonRepo salespersonRepository;
    private final SalespersonCustomerRepository salespersonCustomerRepository;
    private final SalesOpportunityRepository salesOpportunityRepository;

    public SalespersonCustomerService(
            SalespersonRepo salespersonRepository,
            SalespersonCustomerRepository salespersonCustomerRepository,
            SalesOpportunityRepository salesOpportunityRepository) {

        this.salespersonRepository = salespersonRepository;
        this.salespersonCustomerRepository = salespersonCustomerRepository;
        this.salesOpportunityRepository = salesOpportunityRepository;
    }

    @Transactional
    public List<SalespersonCustomerResponse> getCurrentCustomers(
            String salespersonId) {

        String normalizedSalespersonId =
                normalizeSalespersonId(salespersonId);

        salespersonRepository
                .findDetailBySalespersonId(normalizedSalespersonId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Salesperson not found: "
                                + normalizedSalespersonId));

        // 客戶工作台本身不經過商機列表 API，因此在查詢客戶前同步雙簽合約階段。
        salesOpportunityRepository.syncFullySignedContracts(
                normalizedSalespersonId);

        return salespersonCustomerRepository
                .findCurrentCustomersBySalespersonId(
                        normalizedSalespersonId);
    }

    private String normalizeSalespersonId(String salespersonId) {
        if (salespersonId == null
                || salespersonId.trim().isEmpty()) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "salespersonId is required");
        }

        return salespersonId
                .trim()
                .toUpperCase(Locale.ROOT);
    }
}
