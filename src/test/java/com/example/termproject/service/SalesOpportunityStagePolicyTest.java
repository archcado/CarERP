package com.example.termproject.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDateTime;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.SalesOpportunityItemResponse;
import com.example.termproject.dto.UpdateSalesOpportunityStageRequest;
import com.example.termproject.repo.SalesOpportunityRepository;

@ExtendWith(MockitoExtension.class)
class SalesOpportunityStagePolicyTest {

    @Mock
    private SalesOpportunityRepository repository;

    private SalesOpportunityService service;

    @BeforeEach
    void setUp() {
        service = new SalesOpportunityService(repository);
    }

    @Test
    void salespersonCanAdvanceExactlyOneStage() {
        SalesOpportunityItemResponse current = opportunity("assignedCustomer");
        SalesOpportunityItemResponse updated = opportunity("requirementConfirmed");
        when(repository.findByIdAndSalespersonId("OPP001", "S001"))
                .thenReturn(Optional.of(current), Optional.of(updated));
        when(repository.updateStage(
                "OPP001",
                "S001",
                "assignedCustomer",
                "requirementConfirmed"))
                .thenReturn(1);

        SalesOpportunityItemResponse result = service.updateStage(
                "OPP001",
                new UpdateSalesOpportunityStageRequest(
                        "S001",
                        "requirementConfirmed"));

        assertEquals("requirementConfirmed", result.stage());
        verify(repository).updateStage(
                "OPP001",
                "S001",
                "assignedCustomer",
                "requirementConfirmed");
    }

    @Test
    void assignedCustomerWithoutOpportunityCanStartWithDatabaseCustomerId() {
        SalesOpportunityItemResponse created = opportunity(
                "OPP081",
                "CUS081",
                "S002",
                "requirementConfirmed");
        when(repository.findOpenByCustomerAndSalesperson("CUS081", "S002"))
                .thenReturn(Optional.empty(), Optional.of(created));
        when(repository.insertForAssignedCustomer(
                "CUS081",
                "S002",
                "requirementConfirmed"))
                .thenReturn(1);

        SalesOpportunityItemResponse result = service.advanceAssignedCustomer(
                "cus081",
                new UpdateSalesOpportunityStageRequest(
                        "S002",
                        "requirementConfirmed"));

        assertEquals("CUS081", result.customerId());
        assertEquals("requirementConfirmed", result.stage());
        verify(repository).insertForAssignedCustomer(
                "CUS081",
                "S002",
                "requirementConfirmed");
    }

    @Test
    void salespersonCannotSkipStage() {
        when(repository.findByIdAndSalespersonId("OPP001", "S001"))
                .thenReturn(Optional.of(opportunity("assignedCustomer")));

        ResponseStatusException error = assertThrows(
                ResponseStatusException.class,
                () -> service.updateStage(
                        "OPP001",
                        new UpdateSalesOpportunityStageRequest(
                                "S001",
                                "quotationSent")));

        assertEquals(HttpStatus.CONFLICT, error.getStatusCode());
        verify(repository, never()).updateStage(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString());
    }

    @Test
    void salespersonCannotMoveStageBackward() {
        when(repository.findByIdAndSalespersonId("OPP001", "S001"))
                .thenReturn(Optional.of(opportunity("storeExperienceCompleted")));

        ResponseStatusException error = assertThrows(
                ResponseStatusException.class,
                () -> service.updateStage(
                        "OPP001",
                        new UpdateSalesOpportunityStageRequest(
                                "S001",
                                "requirementConfirmed")));

        assertEquals(HttpStatus.CONFLICT, error.getStatusCode());
        verify(repository, never()).updateStage(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString());
    }

    @Test
    void salespersonCannotSetContractSigned() {
        ResponseStatusException error = assertThrows(
                ResponseStatusException.class,
                () -> service.updateStage(
                        "OPP001",
                        new UpdateSalesOpportunityStageRequest(
                                "S001",
                                "contractSigned")));

        assertEquals(HttpStatus.CONFLICT, error.getStatusCode());
        verify(repository, never()).updateStage(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString());
    }

    @Test
    void salespersonCannotSetDealCompleted() {
        ResponseStatusException error = assertThrows(
                ResponseStatusException.class,
                () -> service.updateStage(
                        "OPP001",
                        new UpdateSalesOpportunityStageRequest(
                                "S001",
                                "dealCompleted")));

        assertEquals(HttpStatus.CONFLICT, error.getStatusCode());
        verify(repository, never()).updateStage(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString());
    }

    @Test
    void repeatedSubmissionOfCurrentStageIsIdempotent() {
        SalesOpportunityItemResponse current = opportunity("requirementConfirmed");
        when(repository.findByIdAndSalespersonId("OPP001", "S001"))
                .thenReturn(Optional.of(current));

        SalesOpportunityItemResponse result = service.updateStage(
                "OPP001",
                new UpdateSalesOpportunityStageRequest(
                        "S001",
                        "requirementConfirmed"));

        assertEquals("requirementConfirmed", result.stage());
        verify(repository, never()).updateStage(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString());
    }

    private SalesOpportunityItemResponse opportunity(String stage) {
        return opportunity("OPP001", "CUS001", "S001", stage);
    }

    private SalesOpportunityItemResponse opportunity(
            String opportunityId,
            String customerId,
            String salespersonId,
            String stage) {
        return new SalesOpportunityItemResponse(
                opportunityId,
                customerId,
                salespersonId,
                stage,
                "open",
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                LocalDateTime.of(2026, 7, 24, 10, 0));
    }
}
