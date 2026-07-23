package com.example.termproject.service;

import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.Locale;

import com.example.termproject.dto.ForgotPasswordCodeRequest;
import com.example.termproject.dto.ForgotPasswordRequest;
import com.example.termproject.dto.AuthPrincipal;
import com.example.termproject.dto.ChangePasswordRequest;
import com.example.termproject.dto.LoginRequest;
import com.example.termproject.dto.LoginResponse;
import com.example.termproject.dto.VerifyForgotPasswordCodeRequest;
import com.example.termproject.entity.Employees;
import com.example.termproject.entity.PasswordResetCode;
import com.example.termproject.entity.UserAccount;
import com.example.termproject.exception.LoginException;
import com.example.termproject.repo.PasswordResetCodeRepo;
import com.example.termproject.repo.UserAccountRepo;

import lombok.RequiredArgsConstructor;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
@RequiredArgsConstructor
public class AuthService {

    private static final SecureRandom SECURE_RANDOM = new SecureRandom();
    private static final int CODE_EXPIRY_MINUTES = 10;
    private static final int MAX_CODE_ATTEMPTS = 5;
    private static final int RESEND_INTERVAL_SECONDS = 60;

    private final UserAccountRepo userAccountRepo;
    private final PasswordResetCodeRepo passwordResetCodeRepo;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final JavaMailSender mailSender;

    @Value("${carerp.mail.from}")
    private String mailFrom;

    @Value("${spring.mail.password:}")
    private String mailPassword;

    @Transactional
    public LoginResponse login(LoginRequest request) {

        if (request == null
                || request.getAccount() == null
                || request.getAccount().isBlank()
                || request.getPassword() == null
                || request.getPassword().isBlank()) {

            throw new LoginException("帳號與密碼不可為空");
        }

        String loginAccount = request.getAccount().trim();

        UserAccount account = userAccountRepo
                .findByLoginAccount(loginAccount)
                .orElseThrow(() ->
                        new LoginException("帳號或密碼錯誤")
                );

        if (!Boolean.TRUE.equals(account.getActive())) {
            throw new LoginException("此帳號已停用");
        }

        Employees employee = account.getEmployee();

        if (employee == null) {
            throw new LoginException("帳號未綁定員工");
        }

        if (!"ACTIVE".equalsIgnoreCase(
                employee.getEmploymentStatus())) {

            throw new LoginException("此員工已停用");
        }

        if (account.getRole() == null) {
            throw new LoginException("帳號未設定角色");
        }

        boolean passwordCorrect = passwordEncoder.matches(
                request.getPassword(),
                account.getPasswordHash()
        );

        if (!passwordCorrect) {
            throw new LoginException("帳號或密碼錯誤");
        }

        if (!Boolean.TRUE.equals(account.getRole().getActive())) {
            throw new LoginException("此角色已停用");
        }

        LocalDateTime loginTime = LocalDateTime.now().truncatedTo(ChronoUnit.SECONDS);
        account.setLastLoginAt(loginTime);
        account.setUpdatedAt(loginTime);

        String roleCode = account.getRole().getRoleCode().trim().toUpperCase();

        if (!roleCode.equals("ADMIN")
                && !roleCode.equals("ACCOUNTING")
                && !roleCode.equals("SALES")) {
            throw new LoginException("此帳號角色無法登入系統");
        }

        String token = jwtService.generateToken(
                account.getLoginAccount(),
                employee.getEmployeeId(),
                roleCode,
                request.isRememberMe(),
                account.getUpdatedAt()
        );

        return new LoginResponse(
                token,
                account.getLoginAccount(),
                employee.getEmployeeId(),
                employee.getEmployeeName(),
                employee.getEmployeeEmail(),
                roleCode,
                account.getRole().getRoleName()
        );
    }

    @Transactional(readOnly = true)
    public LoginResponse quickLogin(String authorization) {
        if (authorization == null || !authorization.startsWith("Bearer ")) {
            throw new LoginException("快速登入憑證不存在。");
        }

        String token = authorization.substring(7).trim();
        if (token.isBlank() || !jwtService.isTokenValid(token)) {
            throw new LoginException("快速登入憑證已失效。");
        }

        String loginAccount = jwtService.getLoginAccount(token);
        UserAccount account = userAccountRepo.findByLoginAccount(loginAccount)
                .orElseThrow(() -> new LoginException("快速登入帳號不存在。"));
        Employees employee = account.getEmployee();

        if (!Boolean.TRUE.equals(account.getActive())
                || employee == null
                || !"ACTIVE".equalsIgnoreCase(employee.getEmploymentStatus())
                || account.getRole() == null
                || !Boolean.TRUE.equals(account.getRole().getActive())
                || account.getUpdatedAt() == null) {
            throw new LoginException("快速登入資格已失效。");
        }

        long currentCredentialVersion = account.getUpdatedAt()
                .atZone(ZoneId.systemDefault()).toEpochSecond();
        if (currentCredentialVersion != jwtService.getCredentialVersion(token)) {
            throw new LoginException("帳號或密碼資料已變更，請重新輸入密碼。");
        }

        String roleCode = account.getRole().getRoleCode().trim().toUpperCase();
        if (!roleCode.equals(jwtService.getRoleCode(token))) {
            throw new LoginException("帳號角色已變更，請重新輸入密碼。");
        }

        return new LoginResponse(
                token,
                account.getLoginAccount(),
                employee.getEmployeeId(),
                employee.getEmployeeName(),
                employee.getEmployeeEmail(),
                roleCode,
                account.getRole().getRoleName()
        );
    }

    @Transactional
    public void sendForgotPasswordCode(ForgotPasswordCodeRequest request) {
        if (mailFrom == null || mailFrom.isBlank()
                || mailPassword == null || mailPassword.isBlank()) {
            throw new ResponseStatusException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "Gmail App Password 尚未設定。");
        }
        if (request == null
                || request.account() == null || request.account().isBlank()
                || request.email() == null || request.email().isBlank()) {
            throw new LoginException("Please provide account and email.");
        }

        UserAccount account = userAccountRepo
                .findByLoginAccountIgnoreCase(request.account().trim())
                .orElseThrow(() -> new LoginException("Unable to verify account information."));
        Employees employee = account.getEmployee();
        if (!Boolean.TRUE.equals(account.getActive())
                || employee == null
                || employee.getEmployeeEmail() == null
                || !employee.getEmployeeEmail().trim().equalsIgnoreCase(request.email().trim())) {
            throw new LoginException("Unable to verify account information.");
        }

        LocalDateTime now = LocalDateTime.now();
        passwordResetCodeRepo
                .findTopByUserAccountUserIdOrderByResetIdDesc(account.getUserId())
                .filter(previous -> previous.getLastSentAt()
                        .isAfter(now.minusSeconds(RESEND_INTERVAL_SECONDS)))
                .ifPresent(previous -> {
                    throw new LoginException("Please wait 60 seconds before requesting another code.");
                });

        String code = String.format(Locale.ROOT, "%06d", SECURE_RANDOM.nextInt(1_000_000));
        PasswordResetCode resetCode = new PasswordResetCode();
        resetCode.setUserAccount(account);
        resetCode.setCodeHash(passwordEncoder.encode(code));
        resetCode.setExpiresAt(now.plusMinutes(CODE_EXPIRY_MINUTES));
        resetCode.setAttemptCount(0);
        resetCode.setLastSentAt(now);
        passwordResetCodeRepo.save(resetCode);

        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(mailFrom);
        message.setTo(employee.getEmployeeEmail());
        message.setSubject("智富車庫 ERP 密碼重設驗證碼");
        message.setText(
                "您的密碼重設驗證碼為：" + code
                        + "\n\n驗證碼將於 10 分鐘後失效。若非本人操作，請忽略此郵件。");
        try {
            mailSender.send(message);
        } catch (MailException ex) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_GATEWAY,
                    "無法連線至 Gmail 郵件服務，請檢查網路與 Java 憑證設定。");
        }
    }

    @Transactional(noRollbackFor = LoginException.class)
    public void verifyForgotPasswordCode(VerifyForgotPasswordCodeRequest request) {
        if (request == null
                || request.account() == null || request.account().isBlank()
                || request.email() == null || request.email().isBlank()
                || request.verificationCode() == null || request.verificationCode().isBlank()) {
            throw new LoginException("Please provide account, email, and verification code.");
        }
        verifyResetCode(request.account(), request.email(), request.verificationCode());
    }

    @Transactional(noRollbackFor = LoginException.class)
    public void resetForgottenPassword(ForgotPasswordRequest request) {
        if (request == null
                || request.account() == null || request.account().isBlank()
                || request.email() == null || request.email().isBlank()
                || request.verificationCode() == null || request.verificationCode().isBlank()
                || request.newPassword() == null || request.newPassword().isBlank()) {
            throw new LoginException("Please provide all required reset information.");
        }

        String newPassword = request.newPassword();
        validateNewPassword(newPassword);

        PasswordResetCode resetCode = verifyResetCode(
                request.account(),
                request.email(),
                request.verificationCode());
        UserAccount account = resetCode.getUserAccount();
        LocalDateTime now = LocalDateTime.now();
        resetCode.setUsedAt(now);
        passwordResetCodeRepo.save(resetCode);
        account.setPasswordHash(passwordEncoder.encode(newPassword));
        account.setUpdatedAt(now);
        userAccountRepo.save(account);
    }

    private PasswordResetCode verifyResetCode(
            String accountValue,
            String emailValue,
            String verificationCode) {
        UserAccount account = userAccountRepo
                .findByLoginAccountIgnoreCase(accountValue.trim())
                .orElseThrow(() -> new LoginException("Unable to verify account information."));
        Employees employee = account.getEmployee();
        boolean identityMatches = employee != null
                && employee.getEmployeeEmail() != null
                && employee.getEmployeeEmail().trim().equalsIgnoreCase(emailValue.trim())
                && Boolean.TRUE.equals(account.getActive());

        if (!identityMatches) {
            throw new LoginException("Unable to verify account information.");
        }

        PasswordResetCode resetCode = passwordResetCodeRepo
                .findTopByUserAccountUserIdOrderByResetIdDesc(account.getUserId())
                .orElseThrow(() -> new LoginException("Please request a verification code first."));
        LocalDateTime now = LocalDateTime.now();
        if (resetCode.getUsedAt() != null || !resetCode.getExpiresAt().isAfter(now)) {
            throw new LoginException("Verification code has expired. Please request a new code.");
        }
        if (resetCode.getAttemptCount() >= MAX_CODE_ATTEMPTS) {
            throw new LoginException("Too many verification attempts. Please request a new code.");
        }

        resetCode.setAttemptCount(resetCode.getAttemptCount() + 1);
        if (!passwordEncoder.matches(verificationCode.trim(), resetCode.getCodeHash())) {
            passwordResetCodeRepo.save(resetCode);
            throw new LoginException("Invalid verification code.");
        }

        passwordResetCodeRepo.save(resetCode);
        return resetCode;
    }

    @Transactional
    public void changePassword(AuthPrincipal principal, ChangePasswordRequest request) {
        if (principal == null || principal.loginAccount() == null) {
            throw new LoginException("登入狀態已失效，請重新登入。");
        }
        if (request == null
                || request.currentPassword() == null || request.currentPassword().isBlank()
                || request.newPassword() == null || request.newPassword().isBlank()) {
            throw new LoginException("請完整填寫目前密碼與新密碼。");
        }

        String newPassword = request.newPassword();
        validateNewPassword(newPassword);
        if (newPassword.equals(request.currentPassword())) {
            throw new LoginException("新密碼不可與目前密碼相同。");
        }

        UserAccount account = userAccountRepo
                .findByLoginAccount(principal.loginAccount())
                .orElseThrow(() -> new LoginException("找不到目前登入帳號。"));
        if (!Boolean.TRUE.equals(account.getActive())) {
            throw new LoginException("此帳號已停用。");
        }
        if (!passwordEncoder.matches(request.currentPassword(), account.getPasswordHash())) {
            throw new LoginException("目前密碼不正確。");
        }

        account.setPasswordHash(passwordEncoder.encode(newPassword));
        account.setUpdatedAt(LocalDateTime.now());
        userAccountRepo.save(account);
    }

    static void validateNewPassword(String newPassword) {
        if (newPassword.length() < 8 || newPassword.length() > 72) {
            throw new LoginException("新密碼長度必須介於 8 到 72 個字元。");
        }
        if (!newPassword.matches("[A-Za-z0-9]+")) {
            throw new LoginException("密碼只能包含英文字母與數字。");
        }
    }
}
