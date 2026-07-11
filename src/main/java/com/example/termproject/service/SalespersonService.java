package com.example.termproject.service;

import java.util.List;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.AssignmentStatusRequest;
import com.example.termproject.dto.CreateSalespersonRequest;
import com.example.termproject.dto.SalespersonDetailResponse;
import com.example.termproject.dto.SalespersonListResponse;
import com.example.termproject.dto.UpdateSalespersonRequest;
import com.example.termproject.repo.SalespersonCommandRepository;
import com.example.termproject.repo.SalespersonRepository;
import com.example.termproject.repo.projection.SalespersonDetailProjection;
import com.example.termproject.repo.projection.SalespersonListProjection;

@Service
@Transactional(readOnly = true)
public class SalespersonService {

    private static final int DEFAULT_MAX_ACTIVE_OPPORTUNITIES = 20;

    private final SalespersonRepository salespersonRepository;
    private final SalespersonCommandRepository salespersonCommandRepository;

    public SalespersonService(
            SalespersonRepository salespersonRepository,
            SalespersonCommandRepository salespersonCommandRepository) {

        this.salespersonRepository = salespersonRepository;
        this.salespersonCommandRepository = salespersonCommandRepository;
    }

    public List<SalespersonListResponse> getSalespersonList() {
        return salespersonRepository.findAllSalespersons()
                .stream()
                .map(this::toListResponse)
                .toList();
    }

    public SalespersonDetailResponse getSalespersonDetail(String salespersonId) {
        SalespersonDetailProjection salesperson =
                findSalespersonDetailProjection(salespersonId);
        return toDetailResponse(salesperson);
    }

    @Transactional
    public SalespersonDetailResponse createSalesperson(
            CreateSalespersonRequest request) {

        if (request == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Request body is required");
        }

        String employeeName = normalizeRequired(
                request.employeeName(),
                "employeeName",
                50);

        String nationalId = normalizeOptional(
                request.nationalId(),
                "nationalId",
                10);

        String employeePhone = normalizeOptional(
                request.employeePhone(),
                "employeePhone",
                20);

        String employeeEmail = normalizeEmail(request.employeeEmail());

        String avatarUrl = normalizeOptional(
                request.avatarUrl(),
                "avatarUrl",
                500);

        String note = normalizeOptional(
                request.note(),
                "note",
                500);

        Integer maxActiveOpportunities = normalizeMaxActiveOpportunities(
                request.maxActiveOpportunities());

        Boolean acceptingAssignments =
                request.acceptingAssignments() == null
                        ? Boolean.TRUE
                        : request.acceptingAssignments();

        validateUniqueFieldsForCreate(employeeEmail, nationalId);

        Short salesPositionId = salespersonCommandRepository
                .findSalesPositionId()
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.CONFLICT,
                        "SALES position is missing from employee_positions"));

        try {
            String employeeId = salespersonCommandRepository.insertEmployee(
                    employeeName,
                    nationalId,
                    employeePhone,
                    employeeEmail,
                    salesPositionId,
                    request.hireDate(),
                    request.birthDate(),
                    avatarUrl);

            String salespersonId =
                    salespersonCommandRepository.insertSalesperson(
                            employeeId,
                            maxActiveOpportunities,
                            acceptingAssignments,
                            note);

            return getSalespersonDetail(salespersonId);
        } catch (DataIntegrityViolationException ex) {
            throw toConflictException(ex);
        }
    }

    @Transactional
    public SalespersonDetailResponse updateSalesperson(
            String salespersonId,
            UpdateSalespersonRequest request) {

        if (request == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Request body is required");
        }

        SalespersonDetailProjection existing =
                findSalespersonDetailProjection(salespersonId);
        String normalizedSalespersonId = existing.getSalespersonId();

        String employeeName = normalizeRequired(
                firstNonNull(request.employeeName(), existing.getEmployeeName()),
                "employeeName",
                50);

        String nationalId = normalizeOptional(
                firstNonNull(request.nationalId(), existing.getNationalId()),
                "nationalId",
                10);

        String employeePhone = normalizeOptional(
                firstNonNull(request.employeePhone(), existing.getEmployeePhone()),
                "employeePhone",
                20);

        String employeeEmail = normalizeEmail(
                firstNonNull(request.employeeEmail(), existing.getEmployeeEmail()));

        String avatarUrl = normalizeOptional(
                firstNonNull(request.avatarUrl(), existing.getAvatarUrl()),
                "avatarUrl",
                500);

        String note = normalizeOptional(
                firstNonNull(request.note(), existing.getNote()),
                "note",
                500);

        Integer maxActiveOpportunities =
                request.maxActiveOpportunities() == null
                        ? existing.getMaxActiveOpportunities()
                        : normalizeMaxActiveOpportunities(
                                request.maxActiveOpportunities());

        Boolean acceptingAssignments =
                request.acceptingAssignments() == null
                        ? existing.getAcceptingAssignments()
                        : request.acceptingAssignments();

        validateUniqueFieldsForUpdate(
                normalizedSalespersonId,
                employeeEmail,
                nationalId);

        try {
            int employeeRows =
                    salespersonCommandRepository.updateEmployeeBySalespersonId(
                            normalizedSalespersonId,
                            employeeName,
                            nationalId,
                            employeePhone,
                            employeeEmail,
                            firstNonNull(
                                    request.hireDate(),
                                    existing.getHireDate()),
                            firstNonNull(
                                    request.birthDate(),
                                    existing.getBirthDate()),
                            avatarUrl);

            int salespersonRows =
                    salespersonCommandRepository.updateSalesperson(
                            normalizedSalespersonId,
                            maxActiveOpportunities,
                            acceptingAssignments,
                            note);

            if (employeeRows == 0 || salespersonRows == 0) {
                throw new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Salesperson not found: " + normalizedSalespersonId);
            }

            return getSalespersonDetail(normalizedSalespersonId);
        } catch (DataIntegrityViolationException ex) {
            throw toConflictException(ex);
        }
    }

    @Transactional
    public SalespersonDetailResponse updateAssignmentStatus(
            String salespersonId,
            AssignmentStatusRequest request) {

        String normalizedSalespersonId =
                normalizeSalespersonId(salespersonId);

        if (request == null || request.acceptingAssignments() == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "acceptingAssignments is required");
        }

        if (!salespersonRepository.existsById(normalizedSalespersonId)) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Salesperson not found: " + normalizedSalespersonId);
        }

        int rows = salespersonCommandRepository.updateAssignmentStatus(
                normalizedSalespersonId,
                request.acceptingAssignments());

        if (rows == 0) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Salesperson not found: " + normalizedSalespersonId);
        }

        return getSalespersonDetail(normalizedSalespersonId);
    }

    private SalespersonDetailProjection findSalespersonDetailProjection(
            String salespersonId) {
        String normalizedSalespersonId =
                normalizeSalespersonId(salespersonId);

        return salespersonRepository
                .findDetailBySalespersonId(normalizedSalespersonId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Salesperson not found: " + normalizedSalespersonId));
    }

    private void validateUniqueFieldsForCreate(
            String employeeEmail,
            String nationalId) {

        if (salespersonCommandRepository
                .existsEmployeeEmail(employeeEmail)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "employeeEmail already exists");
        }

        if (salespersonCommandRepository.existsNationalId(nationalId)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "nationalId already exists");
        }
    }

    private void validateUniqueFieldsForUpdate(
            String salespersonId,
            String employeeEmail,
            String nationalId) {

        if (salespersonCommandRepository
                .existsEmployeeEmailForOtherSalesperson(
                        employeeEmail,
                        salespersonId)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "employeeEmail already exists");
        }

        if (salespersonCommandRepository
                .existsNationalIdForOtherSalesperson(
                        nationalId,
                        salespersonId)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "nationalId already exists");
        }
    }

    private SalespersonListResponse toListResponse(
            SalespersonListProjection salesperson) {

        return new SalespersonListResponse(
                salesperson.getSalespersonId(),
                salesperson.getEmployeeId(),
                salesperson.getEmployeeName(),
                salesperson.getEmployeeEmail(),
                salesperson.getEmployeePhone(),
                salesperson.getPositionCode(),
                salesperson.getPositionName(),
                salesperson.getEmploymentStatus(),
                salesperson.getMaxActiveOpportunities(),
                salesperson.getAcceptingAssignments(),
                salesperson.getHireDate(),
                salesperson.getBirthDate(),
                salesperson.getAvatarUrl(),
                salesperson.getTerminatedAt(),
                salesperson.getNote());
    }

    private SalespersonDetailResponse toDetailResponse(
            SalespersonDetailProjection salesperson) {

        return new SalespersonDetailResponse(
                salesperson.getSalespersonId(),
                salesperson.getEmployeeId(),
                salesperson.getEmployeeName(),
                salesperson.getEmployeeEmail(),
                salesperson.getEmployeePhone(),
                salesperson.getPositionCode(),
                salesperson.getPositionName(),
                salesperson.getEmploymentStatus(),
                salesperson.getMaxActiveOpportunities(),
                salesperson.getAcceptingAssignments(),
                salesperson.getHireDate(),
                salesperson.getBirthDate(),
                salesperson.getAvatarUrl(),
                salesperson.getTerminatedAt(),
                salesperson.getNote(),
                salesperson.getCreatedAt(),
                salesperson.getUpdatedAt());
    }

    private String normalizeSalespersonId(String salespersonId) {
        if (salespersonId == null || salespersonId.trim().isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "salespersonId is required");
        }

        return salespersonId.trim();
    }

    private String normalizeRequired(
            String value,
            String fieldName,
            int maxLength) {

        String normalized = normalizeOptional(
                value,
                fieldName,
                maxLength);

        if (normalized == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    fieldName + " is required");
        }

        return normalized;
    }

    private String normalizeOptional(
            String value,
            String fieldName,
            int maxLength) {

        if (value == null) {
            return null;
        }

        String normalized = value.trim();

        if (normalized.isEmpty()) {
            return null;
        }

        if (normalized.length() > maxLength) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    fieldName + " must not exceed "
                            + maxLength + " characters");
        }

        return normalized;
    }

    private String normalizeEmail(String value) {
        String email = normalizeOptional(
                value,
                "employeeEmail",
                100);

        return email == null ? null : email.toLowerCase();
    }

    private Integer normalizeMaxActiveOpportunities(Integer value) {
        if (value == null) {
            return DEFAULT_MAX_ACTIVE_OPPORTUNITIES;
        }

        if (value < 0 || value > 999) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "maxActiveOpportunities must be between 0 and 999");
        }

        return value;
    }

    private ResponseStatusException toConflictException(
            DataIntegrityViolationException ex) {
        String causeMessage = ex.getMostSpecificCause() == null
                ? ""
                : ex.getMostSpecificCause().getMessage();
        String normalizedMessage = causeMessage.toLowerCase();

        if (normalizedMessage.contains("ux_employees_email")
                || normalizedMessage.contains("employee_email")) {
            return new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "employeeEmail already exists",
                    ex);
        }

        if (normalizedMessage.contains("ux_employees_national_id")
                || normalizedMessage.contains("national_id")) {
            return new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "nationalId already exists",
                    ex);
        }

        return new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Employee or salesperson data conflicts with an existing record",
                ex);
    }

    private <T> T firstNonNull(T requestedValue, T existingValue) {
        return requestedValue != null
                ? requestedValue
                : existingValue;
    }
}
