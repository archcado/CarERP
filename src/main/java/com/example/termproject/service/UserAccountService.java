package com.example.termproject.service;

import java.time.LocalDateTime;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.AvailableEmployeeResponse;
import com.example.termproject.dto.CreateUserAccountRequest;
import com.example.termproject.dto.EmployeePositionResponse;
import com.example.termproject.dto.UpdateUserAccountRequest;
import com.example.termproject.dto.UserAccountResponse;
import com.example.termproject.entity.Employees;
import com.example.termproject.entity.EmployeePosition;
import com.example.termproject.entity.Role;
import com.example.termproject.entity.UserAccount;
import com.example.termproject.repo.EmployeeRepo;
import com.example.termproject.repo.EmployeePositionRepo;
import com.example.termproject.repo.RoleRepo;
import com.example.termproject.repo.UserAccountRepo;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class UserAccountService {

    private static final String ADMIN = "ADMIN";

    private final UserAccountRepo userAccountRepo;
    private final EmployeeRepo employeeRepo;
    private final EmployeePositionRepo employeePositionRepo;
    private final RoleRepo roleRepo;
    private final PasswordEncoder passwordEncoder;
    private final JdbcTemplate jdbcTemplate;

    @Transactional(readOnly = true)
    public List<UserAccountResponse> findAll() {
        return userAccountRepo.findAll().stream()
                .sorted(Comparator.comparing(account -> account.getEmployee().getEmployeeId()))
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public UserAccountResponse findById(Long userId) {
        return toResponse(requireAccount(userId));
    }

    @Transactional(readOnly = true)
    public List<AvailableEmployeeResponse> findAvailableEmployees() {
        return employeeRepo.findAllByEmploymentStatusIgnoreCaseOrderByEmployeeId("ACTIVE").stream()
                .filter(employee -> !userAccountRepo.existsByEmployeeEmployeeId(employee.getEmployeeId()))
                .map(employee -> new AvailableEmployeeResponse(
                        employee.getEmployeeId(), employee.getEmployeeName(),
                        employee.getEmployeeEmail(), employee.getNote()))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<EmployeePositionResponse> findPositions() {
        return employeePositionRepo.findAllByOrderByPositionName().stream()
                .map(position -> new EmployeePositionResponse(
                        position.getPositionId(), position.getPositionName()))
                .toList();
    }

    @Transactional
    public UserAccountResponse create(CreateUserAccountRequest request) {
        if (request == null) {
            throw badRequest("請提供帳號資料。");
        }

        String nationalId = required(request.nationalId(), "請輸入身分證字號。")
                .toUpperCase(Locale.ROOT);
        String displayName = required(request.displayName(), "請輸入姓名。");
        String email = required(request.email(), "請輸入電子信箱。");
        String remark = request.remark() == null ? null : request.remark().trim();
        String username = normalizedUsername(request.username());
        String password = validatePassword(request.password(), true);
        Role role = requireRole(request.role());

        if (userAccountRepo.existsByLoginAccountIgnoreCase(username)) {
            throw conflict("此登入帳號已存在。");
        }

        if (!nationalId.matches("[A-Z][12][0-9]{8}")) {
            throw badRequest("身分證字號格式不正確。");
        }
        if (!email.matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")) {
            throw badRequest("電子信箱格式不正確。");
        }
        if (displayName.length() > 50 || email.length() > 100
                || (remark != null && remark.length() > 500)) {
            throw badRequest("員工資料超過允許長度。");
        }

        if (request.positionId() == null) {
            throw badRequest("請選擇員工職位。");
        }
        EmployeePosition position = employeePositionRepo.findById(request.positionId())
                .orElseThrow(() -> badRequest("請選擇有效的員工職位。"));
        String employeeCode = jdbcTemplate.queryForObject("""
                INSERT INTO dbo.employees
                    (employee_name, national_id, employee_email, position_id,
                     employment_status, note)
                OUTPUT INSERTED.employee_id
                VALUES (?, ?, ?, ?, 'ACTIVE', ?)
                """, String.class, displayName, nationalId, email,
                position.getPositionId(), remark);
        Employees employee = employeeRepo.findByEmployeeId(employeeCode)
                .orElseThrow(() -> new IllegalStateException("員工資料建立失敗。"));

        UserAccount account = new UserAccount();
        account.setEmployee(employee);
        account.setLoginAccount(username);
        account.setPasswordHash(passwordEncoder.encode(password));
        account.setRole(role);
        account.setActive(request.enabled() == null || request.enabled());
        account.setUpdatedAt(LocalDateTime.now());
        return toResponse(userAccountRepo.save(account));
    }

    @Transactional
    public UserAccountResponse update(Long userId, UpdateUserAccountRequest request,
            String currentLoginAccount) {
        if (request == null) {
            throw badRequest("請提供帳號資料。");
        }

        UserAccount account = requireAccount(userId);
<<<<<<< HEAD
=======
        String remark = request.remark() == null ? null : request.remark().trim();
        if (remark != null && remark.length() > 500) {
            throw badRequest("帳號備註不可超過 500 個字元。");
        }
        if (remark != null && remark.isEmpty()) {
            remark = null;
        }
>>>>>>> master
        Role newRole = requireRole(request.role());
        boolean newEnabled = request.enabled() == null
                ? Boolean.TRUE.equals(account.getActive()) : request.enabled();

        validateProtectedAccountChange(account, newRole, newEnabled, currentLoginAccount);
        account.setRole(newRole);
        account.setActive(newEnabled);

        if (request.password() != null && !request.password().isBlank()) {
            account.setPasswordHash(passwordEncoder.encode(validatePassword(request.password(), false)));
        }
<<<<<<< HEAD
=======
        account.getEmployee().setNote(remark);
        account.getEmployee().setUpdatedAt(LocalDateTime.now());
>>>>>>> master
        account.setUpdatedAt(LocalDateTime.now());
        return toResponse(userAccountRepo.save(account));
    }

    @Transactional
    public UserAccountResponse updateStatus(Long userId, boolean enabled,
            String currentLoginAccount) {
        UserAccount account = requireAccount(userId);
        validateProtectedAccountChange(account, account.getRole(), enabled, currentLoginAccount);
        account.setActive(enabled);
        account.setUpdatedAt(LocalDateTime.now());
        return toResponse(userAccountRepo.save(account));
    }

    private void validateProtectedAccountChange(UserAccount account, Role newRole,
            boolean newEnabled, String currentLoginAccount) {
        if (!newEnabled && account.getLoginAccount().equalsIgnoreCase(currentLoginAccount)) {
            throw conflict("目前登入中的帳號不可停用自己。");
        }

        boolean currentlyEnabledAdmin = Boolean.TRUE.equals(account.getActive())
                && ADMIN.equalsIgnoreCase(account.getRole().getRoleCode());
        boolean remainsEnabledAdmin = newEnabled
                && ADMIN.equalsIgnoreCase(newRole.getRoleCode());
        if (currentlyEnabledAdmin && !remainsEnabledAdmin
                && userAccountRepo.countByRoleRoleCodeAndActiveTrue(ADMIN) <= 1) {
            throw conflict("系統至少需要保留一個啟用中的管理員帳號。");
        }
    }

    private UserAccount requireAccount(Long userId) {
        return userAccountRepo.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "找不到指定的帳號。"));
    }

    private Role requireRole(String roleCode) {
        String normalized = required(roleCode, "請選擇權限角色。").toUpperCase(Locale.ROOT);
        if (!List.of("ADMIN", "ACCOUNTING", "SALES").contains(normalized)) {
            throw badRequest("不支援的權限角色。");
        }
        return roleRepo.findByRoleCodeAndActiveTrue(normalized)
                .orElseThrow(() -> badRequest("指定的權限角色目前不可用。"));
    }

    private String normalizedUsername(String value) {
        String username = required(value, "請輸入登入帳號。");
        if (!username.matches("[A-Za-z0-9._-]+")) {
            throw badRequest("登入帳號只能使用英文字母、數字、句點、底線或連字號。");
        }
        if (username.length() > 100) {
            throw badRequest("登入帳號不可超過 100 個字元。");
        }
        return username;
    }

    private String validatePassword(String value, boolean required) {
        if (value == null || value.isBlank()) {
            if (required) throw badRequest("請設定初始密碼。");
            return value;
        }
        if (value.length() < 8) throw badRequest("密碼至少需要 8 個字元。");
        if (value.length() > 72) throw badRequest("密碼不可超過 72 個字元。");
        return value;
    }

    private String required(String value, String message) {
        if (value == null || value.isBlank()) throw badRequest(message);
        return value.trim();
    }

    private ResponseStatusException badRequest(String message) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
    }

    private ResponseStatusException conflict(String message) {
        return new ResponseStatusException(HttpStatus.CONFLICT, message);
    }

    private UserAccountResponse toResponse(UserAccount account) {
        Employees employee = account.getEmployee();
        Role role = account.getRole();
        return new UserAccountResponse(
                account.getUserId(), employee.getEmployeeId(), account.getLoginAccount(),
                employee.getEmployeeName(), employee.getEmployeeEmail(), role.getRoleCode(),
                role.getRoleName(), Boolean.TRUE.equals(account.getActive()),
                account.getLastLoginAt(), account.getCreatedAt(), employee.getNote());
    }
}
