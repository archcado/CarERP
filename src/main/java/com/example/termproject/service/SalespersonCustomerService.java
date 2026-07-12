package com.example.termproject.service;

import java.util.List;
import java.util.Locale;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.SalespersonCustomerResponse;
import com.example.termproject.repo.SalespersonCustomerRepository;
import com.example.termproject.repo.SalespersonRepository;

@Service
@Transactional(readOnly = true)
public class SalespersonCustomerService {

    private final SalespersonRepository salespersonRepository;
    private final SalespersonCustomerRepository salespersonCustomerRepository;

    public SalespersonCustomerService(
            SalespersonRepository salespersonRepository,
            SalespersonCustomerRepository salespersonCustomerRepository) {

        this.salespersonRepository = salespersonRepository;
        this.salespersonCustomerRepository = salespersonCustomerRepository;
    }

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
