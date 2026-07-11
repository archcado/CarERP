package com.example.termproject.service;

import jakarta.servlet.http.HttpSession;

import org.springframework.stereotype.Service;

@Service
public class AuthService {

    public boolean isLogin(HttpSession session) {
        return session.getAttribute("loginUser") != null;
    }

    public String getRoleName(HttpSession session) {
        return (String) session.getAttribute("roleName");
    }

    public boolean hasRole(HttpSession session, String... allowedRoles) {
        String roleName = getRoleName(session);

        if (roleName == null) {
            return false;
        }

        for (String allowedRole : allowedRoles) {
            if (roleName.equals(allowedRole)) {
                return true;
            }
        }

        return false;
    }
}