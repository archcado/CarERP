package com.example.termproject.controller;

<<<<<<< HEAD
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.LoginRequest;
import com.example.termproject.service.EmployeeService;

@RestController
=======
import java.util.Optional;

import jakarta.servlet.http.HttpSession;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import com.example.termproject.dto.ApiResponse;
import com.example.termproject.dto.LoginRequest;
import com.example.termproject.dto.UserSessionInfo;
import com.example.termproject.entity.Employees;
import com.example.termproject.service.EmployeeService;

@RestController
@CrossOrigin(origins = "http://127.0.0.1:5500", allowCredentials = "true")
>>>>>>> login
public class EmployeeController {

    private final EmployeeService employeeService;

    public EmployeeController(EmployeeService employeeService) {
        this.employeeService = employeeService;
    }

    @PostMapping("/api/login")
<<<<<<< HEAD
    public String login(@RequestBody LoginRequest request) {

        boolean success = employeeService.login(
                request.getAccount(),
                request.getPassword());

        if (success) {
            return "Login Success";
        }

        return "Error";
=======
    public ResponseEntity<ApiResponse<UserSessionInfo>> login(
            @RequestBody LoginRequest request,
            HttpSession session
    ) {
        Optional<Employees> empOpt = employeeService.loginAndGetEmployee(
                request.getAccount(),
                request.getPassword()
        );

        if (empOpt.isEmpty()) {
            return ResponseEntity
                    .status(HttpStatus.UNAUTHORIZED)
                    .body(ApiResponse.fail("帳號或密碼錯誤"));
        }

        Employees emp = empOpt.get();

        String account = emp.getAccount();
        String employeeName = emp.getEmployeeName();
        String roleName = emp.getPosition().getPositionName();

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
>>>>>>> login
    }
}