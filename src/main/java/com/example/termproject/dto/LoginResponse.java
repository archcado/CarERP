package com.example.termproject.dto;

import lombok.Data;

@Data
public class LoginResponse {

    private String accountId;
    private String loginAccount;

    private String employeeId;
    private String displayName;
    private String employeeEmail;

    private String roleCode;
    private String roleName;

    private String accountStatus;

    public LoginResponse(
            String accountId,
            String loginAccount,
            String employeeId,
            String displayName,
            String employeeEmail,
            String roleCode,
            String roleName,
            String accountStatus
    ) {
        this.accountId = accountId;
        this.loginAccount = loginAccount;
        this.employeeId = employeeId;
        this.displayName = displayName;
        this.employeeEmail = employeeEmail;
        this.roleCode = roleCode;
        this.roleName = roleName;
        this.accountStatus = accountStatus;
    }

    public String getAccountId() {
        return accountId;
    }

    public String getLoginAccount() {
        return loginAccount;
    }

    public String getEmployeeId() {
        return employeeId;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getEmployeeEmail() {
        return employeeEmail;
    }

    public String getRoleCode() {
        return roleCode;
    }

    public String getRoleName() {
        return roleName;
    }

    public String getAccountStatus() {
        return accountStatus;
    }
}