package com.example.termproject.dto;

public record UpdateUserAccountRequest(
        String password,
        String role,
        Boolean enabled,
        String remark) {
}
