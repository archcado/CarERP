package com.example.termproject.service;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;

import org.junit.jupiter.api.Test;

import com.example.termproject.exception.LoginException;

class AuthPasswordPolicyTest {

    @Test
    void acceptsOnlyEnglishLettersAndNumbers() {
        assertDoesNotThrow(() -> AuthService.validateNewPassword("Abcd1234"));
    }

    @Test
    void rejectsNonAsciiPasswordCharacters() {
        assertThrows(
                LoginException.class,
                () -> AuthService.validateNewPassword("密碼123456"));
        assertThrows(
                LoginException.class,
                () -> AuthService.validateNewPassword("Abcd-1234"));
    }
}
