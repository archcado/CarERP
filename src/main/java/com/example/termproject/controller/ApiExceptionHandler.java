package com.example.termproject.controller;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.converter.HttpMessageNotReadableException;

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
