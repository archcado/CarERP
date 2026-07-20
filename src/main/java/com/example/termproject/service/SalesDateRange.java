package com.example.termproject.service;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeParseException;

import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

public record SalesDateRange(
        LocalDate from,
        LocalDate toExclusive,
        String period) {

    public static SalesDateRange required(
            String period,
            String from,
            String to) {

        String normalizedPeriod = normalizeOptional(period);
        String normalizedFrom = normalizeOptional(from);
        String normalizedTo = normalizeOptional(to);

        if (normalizedPeriod != null) {
            if (normalizedFrom != null || normalizedTo != null) {
                throw badRequest("period cannot be combined with from or to");
            }
            return fromPeriod(normalizedPeriod);
        }

        SalesDateRange range = optional(normalizedFrom, normalizedTo);
        if (range == null) {
            throw badRequest("period or both from and to are required");
        }
        return range;
    }

    public static SalesDateRange optional(String from, String to) {
        String normalizedFrom = normalizeOptional(from);
        String normalizedTo = normalizeOptional(to);

        if (normalizedFrom == null && normalizedTo == null) {
            return null;
        }
        if (normalizedFrom == null || normalizedTo == null) {
            throw badRequest("from and to must be provided together");
        }

        LocalDate fromDate = parseDate(normalizedFrom, "from");
        LocalDate toDate = parseDate(normalizedTo, "to");
        if (!fromDate.isBefore(toDate)) {
            throw badRequest("from must be before to");
        }

        return new SalesDateRange(fromDate, toDate, null);
    }

    public LocalDateTime fromDateTime() {
        return from.atStartOfDay();
    }

    public LocalDateTime toExclusiveDateTime() {
        return toExclusive.atStartOfDay();
    }

    private static SalesDateRange fromPeriod(String period) {
        if (!period.matches("^\\d{4}-(0[1-9]|1[0-2])$")) {
            throw badRequest("period must match YYYY-MM");
        }

        try {
            YearMonth yearMonth = YearMonth.parse(period);
            return new SalesDateRange(
                    yearMonth.atDay(1),
                    yearMonth.plusMonths(1).atDay(1),
                    period);
        } catch (DateTimeParseException ex) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "period must match YYYY-MM",
                    ex);
        }
    }

    private static LocalDate parseDate(String value, String fieldName) {
        try {
            return LocalDate.parse(value);
        } catch (DateTimeParseException ex) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    fieldName + " must match YYYY-MM-DD",
                    ex);
        }
    }

    private static String normalizeOptional(String value) {
        if (value == null) return null;
        String normalized = value.trim();
        return normalized.isEmpty() ? null : normalized;
    }

    private static ResponseStatusException badRequest(String reason) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, reason);
    }
}
