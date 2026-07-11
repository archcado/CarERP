package com.example.termproject.repo.projection;

import java.time.LocalDate;
import java.time.LocalDateTime;

public interface SalespersonListProjection {
    String getSalespersonId();

    String getEmployeeId();

    String getEmployeeName();

    String getEmployeeEmail();

    String getEmployeePhone();

    String getPositionCode();

    String getPositionName();

    String getEmploymentStatus();

    Integer getMaxActiveOpportunities();

    Boolean getAcceptingAssignments();

    LocalDate getHireDate();

    LocalDate getBirthDate();

    String getAvatarUrl();

    LocalDateTime getTerminatedAt();

    String getNote();
}
