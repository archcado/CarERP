package com.example.termproject.repo.projection;

public interface SalespersonListProjection {
    String getSalespersonId();

    String getEmployeeId();

    String getEmployeeName();

    String getEmployeeEmail();

    String getEmployeePhone();

    String getPositionName();

    String getEmploymentStatus();

    Integer getMaxActiveOpportunities();

    Boolean getAcceptingAssignments();

    String getNote();
}
