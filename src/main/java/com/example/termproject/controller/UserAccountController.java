package com.example.termproject.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.ApiResponse;
import com.example.termproject.dto.AuthPrincipal;
import com.example.termproject.dto.AvailableEmployeeResponse;
import com.example.termproject.dto.CreateUserAccountRequest;
import com.example.termproject.dto.EmployeePositionResponse;
import com.example.termproject.dto.UpdateUserAccountRequest;
import com.example.termproject.dto.UpdateUserAccountStatusRequest;
import com.example.termproject.dto.UserAccountResponse;
import com.example.termproject.service.UserAccountService;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/users")
@PreAuthorize("hasRole('ADMIN')")
@RequiredArgsConstructor
public class UserAccountController {

    private final UserAccountService userAccountService;

    @GetMapping
    public ApiResponse<List<UserAccountResponse>> findAll() {
        return ApiResponse.success("帳號資料載入成功", userAccountService.findAll());
    }

    @GetMapping("/{userId}")
    public ApiResponse<UserAccountResponse> findById(@PathVariable Long userId) {
        return ApiResponse.success("帳號資料載入成功", userAccountService.findById(userId));
    }

    @GetMapping("/available-employees")
    public ApiResponse<List<AvailableEmployeeResponse>> findAvailableEmployees() {
        return ApiResponse.success("可用員工資料載入成功", userAccountService.findAvailableEmployees());
    }

    @GetMapping("/positions")
    public ApiResponse<List<EmployeePositionResponse>> findPositions() {
        return ApiResponse.success("員工職位載入成功", userAccountService.findPositions());
    }

    @PostMapping
    public ResponseEntity<ApiResponse<UserAccountResponse>> create(
            @RequestBody CreateUserAccountRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(
                ApiResponse.success("帳號新增成功", userAccountService.create(request)));
    }

    @PutMapping("/{userId}")
    public ApiResponse<UserAccountResponse> update(@PathVariable Long userId,
            @RequestBody UpdateUserAccountRequest request, Authentication authentication) {
        return ApiResponse.success("帳號更新成功",
                userAccountService.update(userId, request, currentAccount(authentication)));
    }

    @PatchMapping("/{userId}/status")
    public ApiResponse<UserAccountResponse> updateStatus(@PathVariable Long userId,
            @RequestBody UpdateUserAccountStatusRequest request, Authentication authentication) {
        if (request == null || request.enabled() == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "請提供啟用狀態。");
        }
        return ApiResponse.success("帳號狀態更新成功",
                userAccountService.updateStatus(userId, request.enabled(), currentAccount(authentication)));
    }

    private String currentAccount(Authentication authentication) {
        if (authentication == null || !(authentication.getPrincipal() instanceof AuthPrincipal principal)) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "登入狀態無效。");
        }
        return principal.loginAccount();
    }
}
