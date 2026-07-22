package com.example.termproject.dto;

import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class LoginRequest {

    private String account;
    private String password;
    private boolean rememberMe;
}
