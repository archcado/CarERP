package com.example.termproject.controller;

import jakarta.servlet.http.HttpSession;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import com.example.termproject.dto.ApiResponse;
import com.example.termproject.dto.UserSessionInfo;

@RestController
@CrossOrigin(origins = "http://127.0.0.1:5500", allowCredentials = "true")
public class AuthController {

    @GetMapping("/api/me")
    public ResponseEntity<ApiResponse<UserSessionInfo>> me(HttpSession session) {
        String account = (String) session.getAttribute("loginUser");
        String employeeName = (String) session.getAttribute("employeeName");
        String roleName = (String) session.getAttribute("roleName");

        if (account == null) {
            return ResponseEntity
                    .status(HttpStatus.UNAUTHORIZED)
                    .body(ApiResponse.fail("尚未登入"));
        }

        UserSessionInfo user = new UserSessionInfo(account, employeeName, roleName);

        return ResponseEntity.ok(
                ApiResponse.success("已登入", user)
        );
    }

    @PostMapping("/api/logout")
    public ResponseEntity<ApiResponse<String>> logout(HttpSession session) {
        session.invalidate();

        return ResponseEntity.ok(
                ApiResponse.success("登出成功", null)
        );
    }
}