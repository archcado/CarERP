package com.example.termproject.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.FollowUpListResponse;
import com.example.termproject.repo.FollowUpRepository;

@ExtendWith(MockitoExtension.class)
class FollowUpDateRangeTest {

    @Mock
    private FollowUpRepository followUpRepository;

    private FollowUpService followUpService;

    @BeforeEach
    void setUp() {
        followUpService = new FollowUpService(followUpRepository);
    }

    @Test
    void passesEndExclusiveRangeAndNormalizedStatusToRepository() {
        when(followUpRepository.salespersonExists("S001")).thenReturn(true);
        when(followUpRepository.findBySalespersonId(
                eq("S001"),
                org.mockito.ArgumentMatchers.any(LocalDateTime.class),
                org.mockito.ArgumentMatchers.any(LocalDateTime.class),
                eq("completed")))
                .thenReturn(List.of());

        FollowUpListResponse response = followUpService.getFollowUps(
                "s001",
                "2026-04-01",
                "2026-05-01",
                " COMPLETED ");

        ArgumentCaptor<LocalDateTime> fromCaptor =
                ArgumentCaptor.forClass(LocalDateTime.class);
        ArgumentCaptor<LocalDateTime> toCaptor =
                ArgumentCaptor.forClass(LocalDateTime.class);
        verify(followUpRepository).findBySalespersonId(
                eq("S001"),
                fromCaptor.capture(),
                toCaptor.capture(),
                eq("completed"));

        assertEquals(
                LocalDate.of(2026, 4, 1).atStartOfDay(),
                fromCaptor.getValue());
        assertEquals(
                LocalDate.of(2026, 5, 1).atStartOfDay(),
                toCaptor.getValue());
        assertEquals("2026-04-01", response.from());
        assertEquals("2026-05-01", response.to());
        assertEquals("completed", response.status());
        assertEquals(0, response.totalElements());
    }

    @Test
    void rejectsIncompleteRangeAndUnknownStatus() {
        assertThrows(
                ResponseStatusException.class,
                () -> followUpService.getFollowUps(
                        "S001", "2026-04-01", null, null));
        assertThrows(
                ResponseStatusException.class,
                () -> followUpService.getFollowUps(
                        "S001", null, null, "overdue"));
    }
}
