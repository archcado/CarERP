package com.example.termproject.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.time.LocalDate;

import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;

class SalesDateRangeTest {

    @Test
    void resolvesMonthAsEndExclusiveRange() {
        SalesDateRange range = SalesDateRange.required("2026-04", null, null);

        assertEquals(LocalDate.of(2026, 4, 1), range.from());
        assertEquals(LocalDate.of(2026, 5, 1), range.toExclusive());
        assertEquals("2026-04", range.period());
    }

    @Test
    void resolvesExplicitDateRange() {
        SalesDateRange range = SalesDateRange.required(
                null,
                "2026-01-01",
                "2026-08-01");

        assertEquals(LocalDate.of(2026, 1, 1), range.from());
        assertEquals(LocalDate.of(2026, 8, 1), range.toExclusive());
        assertNull(range.period());
    }

    @Test
    void rejectsMixedPeriodAndDateRange() {
        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> SalesDateRange.required(
                        "2026-04",
                        "2026-04-01",
                        "2026-05-01"));

        assertEquals(400, exception.getStatusCode().value());
    }

    @Test
    void rejectsIncompleteOrReversedDateRange() {
        assertThrows(
                ResponseStatusException.class,
                () -> SalesDateRange.optional("2026-04-01", null));
        assertThrows(
                ResponseStatusException.class,
                () -> SalesDateRange.optional("2026-05-01", "2026-04-01"));
    }
}
