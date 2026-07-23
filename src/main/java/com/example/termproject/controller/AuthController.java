package com.example.termproject.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestHeader;

import com.example.termproject.dto.ApiResponse;
import com.example.termproject.dto.AuthPrincipal;
import com.example.termproject.dto.ChangePasswordRequest;
import com.example.termproject.dto.ForgotPasswordRequest;
import com.example.termproject.dto.ForgotPasswordCodeRequest;
import com.example.termproject.dto.LoginRequest;
import com.example.termproject.dto.LoginResponse;
import com.example.termproject.dto.VerifyForgotPasswordCodeRequest;
import com.example.termproject.service.AuthService;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    @PostMapping("/login")
    public ResponseEntity<ApiResponse<LoginResponse>> login(
            @RequestBody LoginRequest request) {

        LoginResponse response = authService.login(request);

        return ResponseEntity.ok(
                ApiResponse.success("登入成功", response)
        );
    }

    @PostMapping("/change-password")
    public ResponseEntity<ApiResponse<Void>> changePassword(
            @AuthenticationPrincipal AuthPrincipal principal,
            @RequestBody ChangePasswordRequest request) {
        authService.changePassword(principal, request);
        return ResponseEntity.ok(ApiResponse.success("密碼修改成功", null));
    }

    @PostMapping("/quick-login")
    public ResponseEntity<ApiResponse<LoginResponse>> quickLogin(
            @RequestHeader(value = "Authorization", required = false) String authorization) {
        LoginResponse response = authService.quickLogin(authorization);
        return ResponseEntity.ok(ApiResponse.success("快速登入驗證成功", response));
    }

    @PostMapping("/forgot-password")
    public ResponseEntity<ApiResponse<Void>> forgotPassword(
            @RequestBody ForgotPasswordRequest request) {
        authService.resetForgottenPassword(request);
        return ResponseEntity.ok(
                ApiResponse.success("Password reset successfully.", null)
        );
    }

    @PostMapping("/forgot-password/send-code")
    public ResponseEntity<ApiResponse<Void>> sendForgotPasswordCode(
            @RequestBody ForgotPasswordCodeRequest request) {
        authService.sendForgotPasswordCode(request);
        return ResponseEntity.ok(
                ApiResponse.success("Verification code sent.", null)
        );
    }

    @PostMapping("/forgot-password/verify-code")
    public ResponseEntity<ApiResponse<Void>> verifyForgotPasswordCode(
            @RequestBody VerifyForgotPasswordCodeRequest request) {
        authService.verifyForgotPasswordCode(request);
        return ResponseEntity.ok(
                ApiResponse.success("Verification code confirmed.", null)
        );
    }
}
