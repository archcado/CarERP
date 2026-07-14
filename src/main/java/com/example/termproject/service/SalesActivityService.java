package com.example.termproject.service;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeParseException;
import java.util.Locale;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.SalesActivityListResponse;
import com.example.termproject.repo.SalesActivityRepository;

@Service
@Transactional(readOnly = true)
public class SalesActivityService {

    private static final int DEFAULT_PAGE = 0;
    private static final int DEFAULT_SIZE = 20;
    private static final int MAX_SIZE = 100;

    private static final Map<String, String> ACTIVITY_TYPE_ALIAS_MAP = Map.ofEntries(
            Map.entry("PHONE", "phoneCall"),
            Map.entry("PHONECALL", "phoneCall"),
            Map.entry("MESSAGE", "message"),
            Map.entry("VEHICLE_VIEWING", "vehicleViewing"),
            Map.entry("TEST_DRIVE", "testDrive"),
            Map.entry("QUOTATION", "quotation"),
            Map.entry("CONTRACT_DISCUSSION", "contractDiscussion"),
            Map.entry("FOLLOW_UP", "followUp"));

    private final SalesActivityRepository salesActivityRepository;

    public SalesActivityService(SalesActivityRepository salesActivityRepository) {
        this.salesActivityRepository = salesActivityRepository;
    }

    public SalesActivityListResponse getActivities(
            String salespersonId,
            String customerId,
            String from,
            String to,
            String activityType,
            Integer page,
            Integer size) {

        String normalizedSalespersonId = normalizeOptionalSalespersonId(salespersonId);
        String normalizedCustomerId = normalizeOptionalCustomerId(customerId);
        String normalizedActivityType = normalizeOptionalActivityType(activityType);
        int resolvedPage = normalizePage(page);
        int resolvedSize = normalizeSize(size);

        LocalDate fromDate = parseOptionalDate(from, "from");
        LocalDate toDate = parseOptionalDate(to, "to");
        validateDateRange(fromDate, toDate);

        if (normalizedActivityType != null
                && !salesActivityRepository.activityTypeExists(normalizedActivityType)) {

            return new SalesActivityListResponse(
                    java.util.List.of(),
                    resolvedPage,
                    resolvedSize,
                    0,
                    0);
        }

        LocalDateTime fromDateTime = fromDate == null ? null : fromDate.atStartOfDay();
        LocalDateTime toDateTime = toDate == null ? null : toDate.atStartOfDay();

        long totalElements = salesActivityRepository.countActivities(
                normalizedSalespersonId,
                normalizedCustomerId,
                normalizedActivityType,
                fromDateTime,
                toDateTime);

        int totalPages = totalElements == 0
                ? 0
                : (int) Math.ceil((double) totalElements / resolvedSize);

        return new SalesActivityListResponse(
                salesActivityRepository.findActivities(
                        normalizedSalespersonId,
                        normalizedCustomerId,
                        normalizedActivityType,
                        fromDateTime,
                        toDateTime,
                        resolvedPage,
                        resolvedSize),
                resolvedPage,
                resolvedSize,
                totalElements,
                totalPages);
    }

    private String normalizeOptionalSalespersonId(String value) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            return null;
        }

        String upper = normalized.toUpperCase(Locale.ROOT);
        if (!upper.matches("^S\\d{3}$")) {
            throw badRequest("salespersonId must match ^S\\d{3}$");
        }
        return upper;
    }

    private String normalizeOptionalCustomerId(String value) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            return null;
        }

        String upper = normalized.toUpperCase(Locale.ROOT);
        if (!upper.matches("^CUS\\d{3}$")) {
            throw badRequest("customerId must match ^CUS\\d{3}$");
        }
        return upper;
    }

    private String normalizeOptionalActivityType(String value) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            return null;
        }

        if (!normalized.matches("^[A-Za-z][A-Za-z0-9_]{0,29}$")) {
            throw badRequest("activityType format is invalid");
        }

        String upper = normalized.toUpperCase(Locale.ROOT);
        if (ACTIVITY_TYPE_ALIAS_MAP.containsKey(upper)) {
            return ACTIVITY_TYPE_ALIAS_MAP.get(upper);
        }

        if ("PHONECALL".equals(upper)) {
            return "phoneCall";
        }
        if ("VEHICLEVIEWING".equals(upper)) {
            return "vehicleViewing";
        }
        if ("TESTDRIVE".equals(upper)) {
            return "testDrive";
        }
        if ("CONTRACTDISCUSSION".equals(upper)) {
            return "contractDiscussion";
        }
        if ("FOLLOWUP".equals(upper)) {
            return "followUp";
        }
        if ("MESSAGE".equals(upper)) {
            return "message";
        }
        if ("QUOTATION".equals(upper)) {
            return "quotation";
        }

        return normalized;
    }

    private LocalDate parseOptionalDate(String value, String fieldName) {
        String normalized = normalizeOptionalTrimmed(value);
        if (normalized == null) {
            return null;
        }

        try {
            return LocalDate.parse(normalized);
        } catch (DateTimeParseException ex) {
            throw badRequest(fieldName + " must be ISO date YYYY-MM-DD");
        }
    }

    private void validateDateRange(LocalDate fromDate, LocalDate toDate) {
        if (fromDate != null
                && toDate != null
                && !fromDate.isBefore(toDate)) {

            throw badRequest("from must be earlier than to");
        }
    }

    private int normalizePage(Integer page) {
        int resolved = page == null ? DEFAULT_PAGE : page.intValue();
        if (resolved < 0) {
            throw badRequest("page must be >= 0");
        }
        return resolved;
    }

    private int normalizeSize(Integer size) {
        int resolved = size == null ? DEFAULT_SIZE : size.intValue();
        if (resolved < 1 || resolved > MAX_SIZE) {
            throw badRequest("size must be between 1 and 100");
        }
        return resolved;
    }

    private String normalizeOptionalTrimmed(String value) {
        if (value == null) {
            return null;
        }

        String normalized = value.trim();
        return normalized.isEmpty() ? null : normalized;
    }

    private ResponseStatusException badRequest(String reason) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, reason);
    }
}
