package com.example.termproject.repo;

import java.util.Optional;
import java.util.List;

import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.UserAccount;

@Repository
public interface UserAccountRepo
        extends JpaRepository<UserAccount, Long> {

    @Override
    @EntityGraph(attributePaths = { "employee", "role" })
    List<UserAccount> findAll();

    @EntityGraph(attributePaths = {
            "employee",
            "role"
    })
    Optional<UserAccount> findByLoginAccount(String loginAccount);

    @EntityGraph(attributePaths = {
            "employee",
            "role"
    })
    Optional<UserAccount> findByLoginAccountIgnoreCase(String loginAccount);

    boolean existsByLoginAccount(String loginAccount);

    boolean existsByLoginAccountIgnoreCase(String loginAccount);

    boolean existsByEmployeeEmployeeId(String employeeId);

    long countByRoleRoleCodeAndActiveTrue(String roleCode);
}
