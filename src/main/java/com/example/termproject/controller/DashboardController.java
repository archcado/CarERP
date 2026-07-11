package com.example.termproject.controller;

import jakarta.servlet.http.HttpSession;

import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@CrossOrigin(origins = "http://127.0.0.1:8800", allowCredentials = "true")
public class DashboardController {

    @GetMapping("/api/dashboard")
    public String dashboard(HttpSession session) {
        Object loginUser = session.getAttribute("loginUser");

        if (loginUser == null) {
            return "未登入，禁止存取";
        }

        return "這是 Dashboard 資料，登入者：" + loginUser;
    }
}