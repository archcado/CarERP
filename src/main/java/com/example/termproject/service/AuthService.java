package com.example.termproject.service;

import java.time.LocalDateTime;

import com.example.termproject.dto.LoginRequest;
import com.example.termproject.dto.LoginResponse;
import com.example.termproject.entity.Employees;
import com.example.termproject.entity.UserAccount;
import com.example.termproject.exception.LoginException;
import com.example.termproject.repo.UserAccountRepo;

import lombok.RequiredArgsConstructor;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class AuthService {

    private final UserAccountRepo userAccountRepo;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;

    @Transactional
    public LoginResponse login(LoginRequest request) {

        if (request == null
                || request.getAccount() == null
                || request.getAccount().isBlank()
                || request.getPassword() == null
                || request.getPassword().isBlank()) {

            throw new LoginException("帳號與密碼不可為空");
        }

        String loginAccount = request.getAccount().trim();

        UserAccount account = userAccountRepo
                .findByLoginAccount(loginAccount)
                .orElseThrow(() ->
                        new LoginException("帳號或密碼錯誤")
                );

        if (!Boolean.TRUE.equals(account.getActive())) {
            throw new LoginException("此帳號已停用");
        }

        Employees employee = account.getEmployee();

        if (employee == null) {
            throw new LoginException("帳號未綁定員工");
        }

        if (!"ACTIVE".equalsIgnoreCase(
                employee.getEmploymentStatus())) {

            throw new LoginException("此員工已停用");
        }

        if (account.getRole() == null) {
            throw new LoginException("帳號未設定角色");
        }

        boolean passwordCorrect = passwordEncoder.matches(
                request.getPassword(),
                account.getPasswordHash()
        );

        if (!passwordCorrect) {
            throw new LoginException("帳號或密碼錯誤");
        }

        if (!Boolean.TRUE.equals(account.getRole().getActive())) {
            throw new LoginException("此角色已停用");
        }

        account.setLastLoginAt(LocalDateTime.now());
        account.setUpdatedAt(LocalDateTime.now());

        String roleCode = account.getRole().getRoleCode().trim().toUpperCase();

        if (!roleCode.equals("ADMIN")
                && !roleCode.equals("ACCOUNTING")
                && !roleCode.equals("SALES")) {
            throw new LoginException("此帳號角色無法登入系統");
        }

        String token = jwtService.generateToken(
                account.getLoginAccount(),
                employee.getEmployeeId(),
                roleCode
        );

        return new LoginResponse(
                token,
                account.getLoginAccount(),
                employee.getEmployeeId(),
                employee.getEmployeeName(),
                roleCode,
                account.getRole().getRoleName()
        );
    }
}
