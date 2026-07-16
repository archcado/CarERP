package com.example.termproject.service;

import java.util.List;
import java.util.Locale;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.AccountingSalesEntryResponse;
import com.example.termproject.dto.AccountingSalesResponse;
import com.example.termproject.repo.AccountingSalesQueryRepository;

@Service
@Transactional(readOnly = true)
public class AccountingSalesQueryService {

    private final AccountingSalesQueryRepository accountingSalesQueryRepository;

    public AccountingSalesQueryService(AccountingSalesQueryRepository accountingSalesQueryRepository) {
        this.accountingSalesQueryRepository = accountingSalesQueryRepository;
    }

    public List<AccountingSalesResponse> getAccountingSales() {
        return accountingSalesQueryRepository.findAll();
    }

    public AccountingSalesResponse getAccountingSalesById(String accountingSalesId) {
        String normalized = normalizeAccountingSalesId(accountingSalesId);

        return accountingSalesQueryRepository.findByAccountingSalesId(normalized)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Accounting sales not found: " + normalized));
    }

    public List<AccountingSalesEntryResponse> getAccountingSalesEntries(String accountingSalesId) {
        String normalized = normalizeAccountingSalesId(accountingSalesId);

        if (!accountingSalesQueryRepository.existsByAccountingSalesId(normalized)) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Accounting sales not found: " + normalized);
        }

        return accountingSalesQueryRepository.findEntriesByAccountingSalesId(normalized);
    }

    private String normalizeAccountingSalesId(String accountingSalesId) {
        if (accountingSalesId == null || accountingSalesId.trim().isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "accountingSalesId is required");
        }

        String normalized = accountingSalesId.trim().toUpperCase(Locale.ROOT);
        if (!normalized.matches("^ACS\\d{9}$")) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "accountingSalesId must match ^ACS\\d{9}$");
        }

        return normalized;
    }
}

