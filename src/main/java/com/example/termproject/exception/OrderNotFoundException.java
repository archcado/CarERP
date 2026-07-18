package com.example.termproject.exception;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ResponseStatus;

@ResponseStatus(HttpStatus.NOT_FOUND) //找不到訂單時回傳 HTTP 404 Not Found
public class OrderNotFoundException extends RuntimeException {
    public OrderNotFoundException(String orderId){
        super("找不到訂單編號: " + orderId);
    }
}
