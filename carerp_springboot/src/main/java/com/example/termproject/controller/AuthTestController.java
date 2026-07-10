package com.example.termproject.controller;

import jakarta.servlet.http.HttpSession;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import com.example.termproject.dto.ApiResponse;
import com.example.termproject.service.AuthService;

@RestController
@CrossOrigin(origins = "http://127.0.0.1:5500", allowCredentials = "true")
public class AuthTestController {

    private final AuthService authService;

    public AuthTestController(AuthService authService) {
        this.authService = authService;
    }

    @GetMapping("/api/admin")
    public ResponseEntity<ApiResponse<String>> adminOnly(HttpSession session) {
        if (!authService.isLogin(session)) {
            return ResponseEntity
                    .status(HttpStatus.UNAUTHORIZED)
                    .body(ApiResponse.fail("未登入，禁止存取"));
        }

        if (!authService.hasRole(session, "系統管理員")) {
            return ResponseEntity
                    .status(HttpStatus.FORBIDDEN)
                    .body(ApiResponse.fail("權限不足"));
        }

        return ResponseEntity.ok(
                ApiResponse.success("存取成功", "系統管理員資料")
        );
    }

    @GetMapping("/api/accounting")
    public ResponseEntity<ApiResponse<String>> accountingOnly(HttpSession session) {
        if (!authService.isLogin(session)) {
            return ResponseEntity
                    .status(HttpStatus.UNAUTHORIZED)
                    .body(ApiResponse.fail("未登入，禁止存取"));
        }

        if (!authService.hasRole(session, "系統管理員", "會計人員")) {
            return ResponseEntity
                    .status(HttpStatus.FORBIDDEN)
                    .body(ApiResponse.fail("權限不足"));
        }

        return ResponseEntity.ok(
                ApiResponse.success("存取成功", "會計資料")
        );
    }

    @GetMapping("/api/sales")
    public ResponseEntity<ApiResponse<String>> salesOnly(HttpSession session) {
        if (!authService.isLogin(session)) {
            return ResponseEntity
                    .status(HttpStatus.UNAUTHORIZED)
                    .body(ApiResponse.fail("未登入，禁止存取"));
        }

        if (!authService.hasRole(session, "系統管理員", "業務人員")) {
            return ResponseEntity
                    .status(HttpStatus.FORBIDDEN)
                    .body(ApiResponse.fail("權限不足"));
        }

        return ResponseEntity.ok(
                ApiResponse.success("存取成功", "業務資料")
        );
    }
}