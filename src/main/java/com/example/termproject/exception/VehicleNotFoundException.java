package com.example.termproject.exception;

public class VehicleNotFoundException extends RuntimeException {
    public VehicleNotFoundException(String vehicleId) {
        super("找不到車輛編號: " + vehicleId);
    }
}