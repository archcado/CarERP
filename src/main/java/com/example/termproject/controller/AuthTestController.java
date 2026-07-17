package com.example.termproject.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.ApiResponse;

@RestController
@RequestMapping("/api/test")
public class AuthTestController {

    @GetMapping("/admin")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<ApiResponse<String>> adminOnly() {
        return ResponseEntity.ok(
                ApiResponse.success("存取成功", "系統管理員資料")
        );
    }

    @GetMapping("/accounting")
    @PreAuthorize("hasAnyRole('ADMIN', 'ACCOUNTING')")
    public ResponseEntity<ApiResponse<String>> accountingOnly() {
        return ResponseEntity.ok(
                ApiResponse.success("存取成功", "帳務資料")
        );
    }

    @GetMapping("/sales")
    @PreAuthorize("hasAnyRole('ADMIN', 'SALES')")
    public ResponseEntity<ApiResponse<String>> salesOnly() {
        return ResponseEntity.ok(
                ApiResponse.success("存取成功", "業務資料")
        );
    }
}