package com.example.termproject.dto;

public record UpdateUserAccountRequest(
        String password,
        String role,
<<<<<<< HEAD
        Boolean enabled) {
=======
        Boolean enabled,
        String remark) {
>>>>>>> master
}
