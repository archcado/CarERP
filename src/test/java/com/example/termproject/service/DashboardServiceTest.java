package com.example.termproject.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDate;
import java.time.LocalDateTime;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.example.termproject.dto.DashboardSummaryResponse;
import com.example.termproject.repo.DashboardRepository;
import com.example.termproject.repo.DashboardRepository.DashboardSummaryRow;

@ExtendWith(MockitoExtension.class)
class DashboardServiceTest {

    @Mock
    private DashboardRepository dashboardRepository;

    @Test
    void returnsOrderMetricsForRequestedMonth() {
        DashboardSummaryRow row = new DashboardSummaryRow(
                1L,
                2L,
                3L,
                4L,
                5L,
                6L,
                7L,
                8L,
                9L,
                10L,
                11L,
                12L,
                13L,
                14L,
                15L,
                16L,
                LocalDateTime.of(2026, 7, 20, 12, 0));
        when(dashboardRepository.findSummary(
                LocalDate.of(2026, 7, 1),
                LocalDate.of(2026, 8, 1)))
                .thenReturn(row);

        DashboardSummaryResponse response =
                new DashboardService(dashboardRepository)
                        .getSummary("2026-07", "ADMIN");

        assertNotNull(response.orders());
        assertEquals(10L, response.orders().monthlyCreatedOrders());
        assertEquals(11L, response.orders().pendingOrders());
        assertEquals(12L, response.orders().monthlyCompletedOrders());
        assertEquals(13L, response.orders().monthlyCancelledOrders());
        assertEquals(2L, response.overview().completedOrders());
        verify(dashboardRepository).findSummary(
                LocalDate.of(2026, 7, 1),
                LocalDate.of(2026, 8, 1));
    }
}
