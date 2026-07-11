package com.example.termproject.repo.projection;

import java.time.LocalDateTime;

public interface SalespersonDetailProjection extends SalespersonListProjection {
    String getNationalId();

    LocalDateTime getCreatedAt();

    LocalDateTime getUpdatedAt();
}
