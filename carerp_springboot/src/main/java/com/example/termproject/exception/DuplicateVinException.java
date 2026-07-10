package com.example.termproject.exception;

public class DuplicateVinException extends RuntimeException {
    public DuplicateVinException(String vin) {
        super("車身號碼 (VIN) 已存在，請勿重複新增: " + vin);
    }
}
