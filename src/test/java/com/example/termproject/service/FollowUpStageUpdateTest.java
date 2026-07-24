package com.example.termproject.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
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

import com.example.termproject.dto.CompleteFollowUpRequest;
import com.example.termproject.dto.FollowUpResponse;
import com.example.termproject.repo.FollowUpRepository;
import com.example.termproject.repo.FollowUpRepository.OpportunityStageSnapshot;

@ExtendWith(MockitoExtension.class)
class FollowUpStageUpdateTest {

    @Mock
    private FollowUpRepository followUpRepository;

    private FollowUpService followUpService;

    @BeforeEach
    void setUp() {
        followUpService = new FollowUpService(followUpRepository);
    }

    @Test
    void mapsActualDropdownResultsToSalesStages() {
        assertEquals(
                "requirementConfirmed",
                FollowUpService.mapResultToStageCode("已聯絡"));
        assertEquals(
                "storeExperienceCompleted",
                FollowUpService.mapResultToStageCode("已安排到店"));
        assertEquals(
                "quotationSent",
                FollowUpService.mapResultToStageCode("已送出報價"));
        assertNull(FollowUpService.mapResultToStageCode("未接聽"));
        assertNull(FollowUpService.mapResultToStageCode("稍後回覆"));
        assertNull(FollowUpService.mapResultToStageCode("客戶拒絕"));
    }

    @Test
    void completesFollowUpAndAdvancesStageFromDropdownResult() {
        FollowUpResponse followUp = scheduledFollowUp();
        stubFollowUp(followUp);
        when(followUpRepository.findOpportunityStage(
                "OPP001", "C001", "S001"))
                .thenReturn(Optional.of(new OpportunityStageSnapshot(
                        "assignedCustomer", 1, "open")));
        when(followUpRepository.findActiveStageSortOrder(
                "requirementConfirmed"))
                .thenReturn(Optional.of(2));
        when(followUpRepository.advanceOpportunityStage(
                "OPP001",
                "C001",
                "S001",
                "assignedCustomer",
                "requirementConfirmed"))
                .thenReturn(1);
        stubComplete();

        followUpService.complete(
                "S001",
                "FU001",
                new CompleteFollowUpRequest(
                        "已聯絡",
                        "已確認客戶需求",
                        null));

        verify(followUpRepository).advanceOpportunityStage(
                "OPP001",
                "C001",
                "S001",
                "assignedCustomer",
                "requirementConfirmed");
    }

    @Test
    void recordsNonProgressingResultWithoutChangingStage() {
        FollowUpResponse followUp = scheduledFollowUp();
        stubFollowUp(followUp);
        stubComplete();

        followUpService.complete(
                "S001",
                "FU001",
                new CompleteFollowUpRequest(
                        "未接聽",
                        "本次未接聽",
                        null));

        verify(followUpRepository, never()).advanceOpportunityStage(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString());
    }

    @Test
    void doesNotMoveBackwardWhenCustomerIsAlreadyAtLaterStage() {
        FollowUpResponse followUp = scheduledFollowUp();
        stubFollowUp(followUp);
        when(followUpRepository.findOpportunityStage(
                "OPP001", "C001", "S001"))
                .thenReturn(Optional.of(new OpportunityStageSnapshot(
                        "quotationSent", 4, "open")));
        when(followUpRepository.findActiveStageSortOrder(
                "requirementConfirmed"))
                .thenReturn(Optional.of(2));
        stubComplete();

        followUpService.complete(
                "S001",
                "FU001",
                new CompleteFollowUpRequest(
                        "已聯絡",
                        "一般聯絡紀錄",
                        null));

        verify(followUpRepository, never()).advanceOpportunityStage(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString());
    }

    private void stubFollowUp(FollowUpResponse followUp) {
        when(followUpRepository.salespersonExists("S001")).thenReturn(true);
        when(followUpRepository.findByIdAndSalespersonId("FU001", "S001"))
                .thenReturn(Optional.of(followUp));
    }

    private void stubComplete() {
        when(followUpRepository.complete(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.any(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.isNull()))
                .thenReturn(1);
    }

    private FollowUpResponse scheduledFollowUp() {
        return new FollowUpResponse(
                "FU001",
                "C001",
                "OPP001",
                "S001",
                LocalDateTime.of(2026, 7, 24, 10, 0),
                "phone",
                "確認需求",
                "normal",
                "scheduled",
                null,
                null,
                null,
                null,
                null,
                LocalDateTime.of(2026, 7, 23, 10, 0),
                LocalDateTime.of(2026, 7, 23, 10, 0));
    }
}
