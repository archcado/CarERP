package com.example.termproject.exception;

import com.example.termproject.repo.VehicleDependencySummary;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ResponseStatus;

import java.util.List;

@ResponseStatus(HttpStatus.CONFLICT)
public class VehicleDeletionConflictException extends RuntimeException {

    public VehicleDeletionConflictException(String message) {
        super(message);
    }

    public static VehicleDeletionConflictException withDependencies(
            String vehicleId, VehicleDependencySummary dependencySummary) {
        List<String> dependencyDescriptions = dependencySummary.dependencyDescriptions();
        String message = "車輛 " + vehicleId + " 已有關聯資料（"
                + String.join("、", dependencyDescriptions)
                + "），為保留交易歷程無法刪除。";
        return new VehicleDeletionConflictException(message);
    }

    public static VehicleDeletionConflictException fromConstraintGuard(String vehicleId) {
        return new VehicleDeletionConflictException(
                "車輛 " + vehicleId + " 已有關聯資料，為保留交易歷程無法刪除。");
    }
}
