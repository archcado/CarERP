package com.example.termproject.exception;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ResponseStatus;

@ResponseStatus(HttpStatus.BAD_REQUEST)
public class InvalidVehicleStatusException extends RuntimeException {
    public InvalidVehicleStatusException(String status) {
        super("無效的車輛狀態代碼: " + status);
    }
}
