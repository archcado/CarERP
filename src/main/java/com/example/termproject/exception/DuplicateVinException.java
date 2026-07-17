package com.example.termproject.exception;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ResponseStatus;

@ResponseStatus(HttpStatus.CONFLICT)
public class DuplicateVinException extends RuntimeException {
    public DuplicateVinException(String vin) {
        super("車身號碼 (VIN) 已存在，請勿重複新增: " + vin);
    }
}
