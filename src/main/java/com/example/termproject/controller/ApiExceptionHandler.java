package com.example.termproject.controller;

import com.example.termproject.exception.DuplicateVinException;
import com.example.termproject.exception.InvalidVehicleStatusException;
import com.example.termproject.exception.VehicleDeletionConflictException;
import com.example.termproject.exception.VehicleNotFoundException;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.MethodArgumentNotValidException;

@RestControllerAdvice
public class ApiExceptionHandler {

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<ApiErrorResponse> handleResponseStatusException(
            ResponseStatusException ex) {

        HttpStatusCode statusCode = ex.getStatusCode();
        String message = ex.getReason();
        if (message == null || message.isBlank()) {
            if (statusCode instanceof HttpStatus status) {
                message = status.getReasonPhrase();
            } else {
                message = "Request failed";
            }
        }

        return ResponseEntity.status(statusCode).body(
                new ApiErrorResponse(statusCode.value(), message));
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ApiErrorResponse> handleHttpMessageNotReadableException(
            HttpMessageNotReadableException ex) {

        Throwable cause = ex.getMostSpecificCause();
        String message = "Request body format is invalid";
        if (cause != null && cause.getMessage() != null
                && !cause.getMessage().isBlank()) {
            message = cause.getMessage();
        }

        return ResponseEntity.badRequest().body(
                new ApiErrorResponse(HttpStatus.BAD_REQUEST.value(), message));
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ApiErrorResponse> handleMethodArgumentNotValidException(
            MethodArgumentNotValidException ex) {

        String message = ex.getBindingResult()
                .getFieldErrors()
                .stream()
                .findFirst()
                .map(err -> err.getField() + ": " + err.getDefaultMessage())
                .orElse("Request body validation failed");

        return ResponseEntity.badRequest().body(
                new ApiErrorResponse(HttpStatus.BAD_REQUEST.value(), message));
    }

    @ExceptionHandler(VehicleNotFoundException.class)
    public ResponseEntity<ApiErrorResponse> handleVehicleNotFoundException(
            VehicleNotFoundException ex) {
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(
                new ApiErrorResponse(HttpStatus.NOT_FOUND.value(), ex.getMessage()));
    }

    @ExceptionHandler(DuplicateVinException.class)
    public ResponseEntity<ApiErrorResponse> handleDuplicateVinException(
            DuplicateVinException ex) {
        return ResponseEntity.status(HttpStatus.CONFLICT).body(
                new ApiErrorResponse(HttpStatus.CONFLICT.value(), ex.getMessage()));
    }

    @ExceptionHandler(InvalidVehicleStatusException.class)
    public ResponseEntity<ApiErrorResponse> handleInvalidVehicleStatusException(
            InvalidVehicleStatusException ex) {
        return ResponseEntity.badRequest().body(
                new ApiErrorResponse(HttpStatus.BAD_REQUEST.value(), ex.getMessage()));
    }

    @ExceptionHandler(VehicleDeletionConflictException.class)
    public ResponseEntity<ApiErrorResponse> handleVehicleDeletionConflictException(
            VehicleDeletionConflictException ex) {
        return ResponseEntity.status(HttpStatus.CONFLICT).body(
                new ApiErrorResponse(HttpStatus.CONFLICT.value(), ex.getMessage()));
    }

    @ExceptionHandler(DataIntegrityViolationException.class)
    public ResponseEntity<ApiErrorResponse> handleDataIntegrityViolationException(
            DataIntegrityViolationException ex) {

        Throwable cause = ex.getMostSpecificCause();
        String causeMessage = (cause == null || cause.getMessage() == null)
                ? ""
                : cause.getMessage();
        String normalizedCauseMessage = causeMessage.toLowerCase();

        String message = "Data integrity violation";
        if (normalizedCauseMessage.contains("ux_employees_email")
                || normalizedCauseMessage.contains("employee_email")) {
            message = "employeeEmail already exists";
        } else if (normalizedCauseMessage.contains("ux_employees_national_id")
                || normalizedCauseMessage.contains("national_id")) {
            message = "nationalId already exists";
        }

        return ResponseEntity.status(HttpStatus.CONFLICT).body(
                new ApiErrorResponse(HttpStatus.CONFLICT.value(), message));
    }

    private record ApiErrorResponse(int status, String message) {
    }
}
