package com.example.termproject.dto;

import java.time.LocalDate;

/**
 * PUT 更新用 DTO。
 *
 * 為了兼容目前前端表單，欄位可以省略；
 * 省略的欄位會保留資料庫原值。
 */
public record UpdateSalespersonRequest(
        String employeeName,
        String nationalId,
        String employeePhone,
        String employeeEmail,
        LocalDate hireDate,
        LocalDate birthDate,
        String avatarUrl,
        String note,
        Integer maxActiveOpportunities,
        Boolean acceptingAssignments) {
}
