package com.example.termproject.repo;

import java.util.ArrayList;
import java.util.List;

public record VehicleDependencySummary(
        long orderCount,
        long procurementCount,
        long documentCount,
        long maintenanceCount,
        long imageCount) {

    public boolean hasDependencies() {
        return orderCount > 0
                || procurementCount > 0
                || documentCount > 0
                || maintenanceCount > 0
                || imageCount > 0;
    }

    public List<String> dependencyDescriptions() {
        List<String> descriptions = new ArrayList<>();
        if (orderCount > 0) {
            descriptions.add("訂單(" + orderCount + ")");
        }
        if (procurementCount > 0) {
            descriptions.add("採購(" + procurementCount + ")");
        }
        if (documentCount > 0) {
            descriptions.add("文件(" + documentCount + ")");
        }
        if (maintenanceCount > 0) {
            descriptions.add("整備紀錄(" + maintenanceCount + ")");
        }
        if (imageCount > 0) {
            descriptions.add("圖片(" + imageCount + ")");
        }
        return descriptions;
    }
}
