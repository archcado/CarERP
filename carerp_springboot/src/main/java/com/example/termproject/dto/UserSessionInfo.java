package com.example.termproject.dto;

public class UserSessionInfo {

    private String account;
    private String employeeName;
    private String roleName;

    public UserSessionInfo() {
    }

    public UserSessionInfo(String account, String employeeName, String roleName) {
        this.account = account;
        this.employeeName = employeeName;
        this.roleName = roleName;
    }

    public String getAccount() {
        return account;
    }

    public String getEmployeeName() {
        return employeeName;
    }

    public String getRoleName() {
        return roleName;
    }

    public void setAccount(String account) {
        this.account = account;
    }

    public void setEmployeeName(String employeeName) {
        this.employeeName = employeeName;
    }

    public void setRoleName(String roleName) {
        this.roleName = roleName;
    }
}