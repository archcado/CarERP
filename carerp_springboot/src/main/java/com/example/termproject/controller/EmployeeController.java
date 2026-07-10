package com.example.termproject.controller;

import java.util.Optional;

import jakarta.servlet.http.HttpSession;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.ApiResponse;
import com.example.termproject.dto.LoginRequest;
import com.example.termproject.dto.UserSessionInfo;
import com.example.termproject.entity.Employees;
import com.example.termproject.service.EmployeeService;

@RestController
@CrossOrigin(origins = "http://127.0.0.1:5500",allowCredentials = "true")
public class EmployeeController {

    private final EmployeeService employeeService;

    public EmployeeController(EmployeeService employeeService) {
        this.employeeService = employeeService;
    }

    @PostMapping("/api/login")
    public ResponseEntity<ApiResponse<UserSessionInfo>> login(
            @RequestBody LoginRequest request,
            HttpSession session) {

        Optional<Employees> employeeOptional =
                employeeService.loginAndGetEmployee(
                        request.getAccount(),
                        request.getPassword()
                );

        if (employeeOptional.isEmpty()) {
            return ResponseEntity
                    .status(HttpStatus.UNAUTHORIZED)
                    .body(ApiResponse.fail("帳號或密碼錯誤"));
        }

        Employees employee = employeeOptional.get();

        String account = employee.getAccount();
        String employeeName = employee.getEmployeeName();
        String roleName = employee.getPosition().getPositionName();

        session.setAttribute("loginUser", account);
        session.setAttribute("employeeName", employeeName);
        session.setAttribute("roleName", roleName);

        UserSessionInfo userInfo = new UserSessionInfo(
                account,
                employeeName,
                roleName
        );

        return ResponseEntity.ok(
                ApiResponse.success("登入成功", userInfo)
        );
    }
}