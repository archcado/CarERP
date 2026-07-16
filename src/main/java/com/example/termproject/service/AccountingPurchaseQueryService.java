package com.example.termproject.service;

import java.util.List;
import java.util.Locale;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.AccountingPurchaseEntryResponse;
import com.example.termproject.dto.AccountingPurchaseResponse;
import com.example.termproject.repo.AccountingPurchaseQueryRepository;

@Service
@Transactional(readOnly = true)
public class AccountingPurchaseQueryService {

    private final AccountingPurchaseQueryRepository accountingPurchaseQueryRepository;

    public AccountingPurchaseQueryService(AccountingPurchaseQueryRepository accountingPurchaseQueryRepository) {
        this.accountingPurchaseQueryRepository = accountingPurchaseQueryRepository;
    }

    public List<AccountingPurchaseResponse> getAccountingPurchases() {
        return accountingPurchaseQueryRepository.findAll();
    }

    public AccountingPurchaseResponse getAccountingPurchaseById(String accountingPurchaseId) {
        String normalized = normalizeAccountingPurchaseId(accountingPurchaseId);

        return accountingPurchaseQueryRepository.findByAccountingPurchaseId(normalized)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Accounting purchase not found: " + normalized));
    }

    public List<AccountingPurchaseEntryResponse> getAccountingPurchaseEntries(String accountingPurchaseId) {
        String normalized = normalizeAccountingPurchaseId(accountingPurchaseId);

        if (!accountingPurchaseQueryRepository.existsByAccountingPurchaseId(normalized)) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Accounting purchase not found: " + normalized);
        }

        return accountingPurchaseQueryRepository.findEntriesByAccountingPurchaseId(normalized);
    }

    private String normalizeAccountingPurchaseId(String accountingPurchaseId) {
        if (accountingPurchaseId == null || accountingPurchaseId.trim().isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "accountingPurchaseId is required");
        }

        String normalized = accountingPurchaseId.trim().toUpperCase(Locale.ROOT);
        if (!normalized.matches("^ACP\\d{9}$")) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "accountingPurchaseId must match ^ACP\\d{9}$");
        }

        return normalized;
    }
}

