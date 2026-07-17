package com.example.termproject.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.AccountingPurchaseEntryResponse;
import com.example.termproject.dto.AccountingPurchaseResponse;
import com.example.termproject.dto.AccountingSalesEntryResponse;
import com.example.termproject.dto.AccountingSalesResponse;
import com.example.termproject.service.AccountingPurchaseQueryService;
import com.example.termproject.service.AccountingSalesQueryService;

@RestController
@RequestMapping("/api/accounting")
public class AccountingApiController {

    private final AccountingPurchaseQueryService accountingPurchaseQueryService;
    private final AccountingSalesQueryService accountingSalesQueryService;

    public AccountingApiController(
            AccountingPurchaseQueryService accountingPurchaseQueryService,
            AccountingSalesQueryService accountingSalesQueryService) {
        this.accountingPurchaseQueryService = accountingPurchaseQueryService;
        this.accountingSalesQueryService = accountingSalesQueryService;
    }

    @GetMapping("/purchases")
    public List<AccountingPurchaseResponse> getAccountingPurchases() {
        return accountingPurchaseQueryService.getAccountingPurchases();
    }

    @GetMapping("/purchases/{accountingPurchaseId}")
    public AccountingPurchaseResponse getAccountingPurchaseById(
            @PathVariable String accountingPurchaseId) {
        return accountingPurchaseQueryService.getAccountingPurchaseById(accountingPurchaseId);
    }

    @GetMapping("/purchases/{accountingPurchaseId}/entries")
    public List<AccountingPurchaseEntryResponse> getAccountingPurchaseEntries(
            @PathVariable String accountingPurchaseId) {
        return accountingPurchaseQueryService.getAccountingPurchaseEntries(accountingPurchaseId);
    }

    @GetMapping("/sales")
    public List<AccountingSalesResponse> getAccountingSales() {
        return accountingSalesQueryService.getAccountingSales();
    }

    @GetMapping("/sales/{accountingSalesId}")
    public AccountingSalesResponse getAccountingSalesById(
            @PathVariable String accountingSalesId) {
        return accountingSalesQueryService.getAccountingSalesById(accountingSalesId);
    }

    @GetMapping("/sales/{accountingSalesId}/entries")
    public List<AccountingSalesEntryResponse> getAccountingSalesEntries(
            @PathVariable String accountingSalesId) {
        return accountingSalesQueryService.getAccountingSalesEntries(accountingSalesId);
    }
}

