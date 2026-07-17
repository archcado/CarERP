package com.example.termproject.dto;

public record CreateUserAccountRequest(
        String nationalId,
        String displayName,
        String email,
        Byte positionId,
        String remark,
        String username,
        String password,
        String role,
        Boolean enabled) {
}
