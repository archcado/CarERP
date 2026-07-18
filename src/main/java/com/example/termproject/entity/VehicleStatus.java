package com.example.termproject.entity;
 
/**
 * 對應 vehicles.current_status 欄位。
 * DB 對應值：STOCK:販售中, PREPARING:整備中, SOLD:已售出
 */
public enum VehicleStatus {
 
    STOCK("販售中"),
    PREPARING("整備中"),
    SOLD("已售出");
 
    private final String label;
 
    VehicleStatus(String label) {
        this.label = label;
    }
 
    public String getLabel() {
        return label;
    }
}

