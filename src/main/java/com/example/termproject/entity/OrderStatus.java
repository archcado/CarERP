package com.example.termproject.entity;

/**
 * cindy自己的筆記：
 * 本來以為要有表才有Entity
 * 但是 OrderStatus.java 不是在對應一張 DB 表
 * 它對應的是 orders 表裡的 order_status 這一「欄」!!!
 * 註解：PENDING 待處理, COMPLETED 已完成, CANCELLED 已取消
 */

public enum OrderStatus {

    PENDING("待處理"),
    COMPLETED("已完成"),
    CANCELLED("已取消");

    private final String label;

    OrderStatus(String label){
        this.label = label;
    }

    public String getLabel(){
        return label;
    }

}
