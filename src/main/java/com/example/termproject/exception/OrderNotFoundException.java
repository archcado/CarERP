package com.example.termproject.exception;

public class OrderNotFoundException extends NotFoundException {
    public OrderNotFoundException(String orderId){
        super("找不到訂單編號: " + orderId);
    }
}
