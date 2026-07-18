package com.example.termproject.controller;

import com.example.termproject.dto.AuthPrincipal;
import com.example.termproject.dto.SalesProfileResponse;
import com.example.termproject.service.SalesProfileService;

import lombok.RequiredArgsConstructor;

import org.springframework.security.core.Authentication;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/sales")
@RequiredArgsConstructor
public class SalesProfileController {

    private final SalesProfileService salesProfileService;

    @GetMapping("/me")
    @PreAuthorize("hasRole('SALES')")
    public SalesProfileResponse getMyProfile(
            Authentication authentication) {

        AuthPrincipal principal =
                (AuthPrincipal) authentication.getPrincipal();

        return salesProfileService.getMyProfile(
                principal.employeeId()
        );
    }
}
