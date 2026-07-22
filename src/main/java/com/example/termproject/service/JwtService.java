package com.example.termproject.service;

import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.Date;

import javax.crypto.SecretKey;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;

@Service
public class JwtService {

    private final SecretKey secretKey;
    private final long expiration;
    private final long rememberMeExpiration;

    public JwtService(
            @Value("${jwt.secret}") String secret,
            @Value("${jwt.expiration}") long expiration,
            @Value("${jwt.remember-me-expiration:7776000000}") long rememberMeExpiration) {

        this.secretKey = Keys.hmacShaKeyFor(
                secret.getBytes(StandardCharsets.UTF_8)
        );

        this.expiration = expiration;
        this.rememberMeExpiration = rememberMeExpiration;
    }

    public String generateToken(
            String loginAccount,
            String employeeId,
            String roleCode,
            boolean rememberMe,
            LocalDateTime credentialUpdatedAt) {

        Date now = new Date();
        long tokenExpiration = rememberMe ? rememberMeExpiration : expiration;
        Date expiresAt = new Date(now.getTime() + tokenExpiration);

        return Jwts.builder()
                .subject(loginAccount)
                .claim("employeeId", employeeId)
                .claim("roleCode", roleCode)
                .claim("credentialVersion", credentialUpdatedAt
                        .atZone(ZoneId.systemDefault()).toEpochSecond())
                .issuedAt(now)
                .expiration(expiresAt)
                .signWith(secretKey)
                .compact();
    }

    public Claims parseToken(String token) {
        return Jwts.parser()
                .verifyWith(secretKey)
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }

    public String getLoginAccount(String token) {
        return parseToken(token).getSubject();
    }

    public String getEmployeeId(String token) {
        return parseToken(token)
                .get("employeeId", String.class);
    }

    public String getRoleCode(String token) {
        return parseToken(token)
                .get("roleCode", String.class);
    }

    public long getCredentialVersion(String token) {
        return parseToken(token).get("credentialVersion", Long.class);
    }

    public boolean isTokenValid(String token) {
        try {
            parseToken(token);
            return true;
        } catch (Exception exception) {
            return false;
        }
    }
}
