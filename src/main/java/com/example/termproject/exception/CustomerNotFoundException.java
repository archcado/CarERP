package com.example.termproject.exception;

public class CustomerNotFoundException extends NotFoundException {
    public CustomerNotFoundException(String customerId) {
        super("找不到客戶編號: " + customerId);
    }
}