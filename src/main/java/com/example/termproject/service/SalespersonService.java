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
import com.example.termproject.entity.Employees;
import com.example.termproject.entity.Salesperson;
import com.example.termproject.repo.SalespersonCommandRepository;
import com.example.termproject.repo.SalespersonRepository;

import jakarta.persistence.EntityManager;

@Service
@Transactional(readOnly = true)
public class SalespersonService {

    private static final int DEFAULT_MAX_ACTIVE_OPPORTUNITIES = 20;

    private final SalespersonRepository salespersonRepository;
    private final SalespersonCommandRepository salespersonCommandRepository;
    private final EntityManager entityManager;

    public SalespersonService(
            SalespersonRepository salespersonRepository,
            SalespersonCommandRepository salespersonCommandRepository,
            EntityManager entityManager) {

        this.salespersonRepository = salespersonRepository;
        this.salespersonCommandRepository = salespersonCommandRepository;
        this.entityManager = entityManager;
    }

    public List<SalespersonListResponse> getSalespersonList() {
        return salespersonRepository.findAllWithEmployeeOrderBySalespersonIdAsc()
                .stream()
                .map(this::toListResponse)
                .toList();
    }

    public SalespersonDetailResponse getSalespersonDetail(String salespersonId) {
        Salesperson salesperson = findSalespersonEntity(salespersonId);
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
                    avatarUrl,
                    note);

            String salespersonId =
                    salespersonCommandRepository.insertSalesperson(
                            employeeId,
                            maxActiveOpportunities,
                            acceptingAssignments);

            entityManager.clear();
            return getSalespersonDetail(salespersonId);
        } catch (DataIntegrityViolationException ex) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Employee or salesperson data conflicts with an existing record",
                    ex);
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

        Salesperson existing = findSalespersonEntity(salespersonId);
        Employees employee = existing.getEmployee();
        String normalizedSalespersonId = existing.getSalespersonId();

        String employeeName = normalizeRequired(
                firstNonNull(request.employeeName(), employee.getEmployeeName()),
                "employeeName",
                50);

        String nationalId = normalizeOptional(
                firstNonNull(request.nationalId(), employee.getNationalId()),
                "nationalId",
                10);

        String employeePhone = normalizeOptional(
                firstNonNull(
                        request.employeePhone(),
                        employee.getEmployeePhone()),
                "employeePhone",
                20);

        String employeeEmail = normalizeEmail(
                firstNonNull(
                        request.employeeEmail(),
                        employee.getEmployeeEmail()));

        String avatarUrl = normalizeOptional(
                firstNonNull(request.avatarUrl(), employee.getAvatarUrl()),
                "avatarUrl",
                500);

        String note = normalizeOptional(
                firstNonNull(request.note(), employee.getNote()),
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
                                    employee.getHireDate()),
                            firstNonNull(
                                    request.birthDate(),
                                    employee.getBirthDate()),
                            avatarUrl,
                            note);

            int salespersonRows =
                    salespersonCommandRepository.updateSalesperson(
                            normalizedSalespersonId,
                            maxActiveOpportunities,
                            acceptingAssignments);

            if (employeeRows == 0 || salespersonRows == 0) {
                throw new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Salesperson not found: " + normalizedSalespersonId);
            }

            entityManager.clear();
            return getSalespersonDetail(normalizedSalespersonId);
        } catch (DataIntegrityViolationException ex) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Employee or salesperson data conflicts with an existing record",
                    ex);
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

        entityManager.clear();
        return getSalespersonDetail(normalizedSalespersonId);
    }

    private Salesperson findSalespersonEntity(String salespersonId) {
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
            Salesperson salesperson) {

        Employees employee = salesperson.getEmployee();

        return new SalespersonListResponse(
                salesperson.getSalespersonId(),
                employee.getEmployeeId(),
                employee.getEmployeeName(),
                employee.getEmploymentStatus(),
                employee.getEmployeePhone(),
                employee.getEmployeeEmail(),
                salesperson.getMaxActiveOpportunities(),
                salesperson.getAcceptingAssignments());
    }

    private SalespersonDetailResponse toDetailResponse(
            Salesperson salesperson) {

        Employees employee = salesperson.getEmployee();

        return new SalespersonDetailResponse(
                salesperson.getSalespersonId(),
                employee.getEmployeeId(),
                employee.getEmployeeName(),
                employee.getEmploymentStatus(),
                employee.getEmployeePhone(),
                employee.getEmployeeEmail(),
                employee.getPosition().getPositionId(),
                employee.getHireDate(),
                employee.getBirthDate(),
                employee.getAvatarUrl(),
                employee.getNote(),
                salesperson.getMaxActiveOpportunities(),
                salesperson.getAcceptingAssignments(),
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

        if (value < 1 || value > 999) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "maxActiveOpportunities must be between 1 and 999");
        }

        return value;
    }

    private <T> T firstNonNull(T requestedValue, T existingValue) {
        return requestedValue != null
                ? requestedValue
                : existingValue;
    }
}
