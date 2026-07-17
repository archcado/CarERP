package com.example.termproject.repo;

import java.util.Optional;

import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.UserAccount;

@Repository
public interface UserAccountRepo
        extends JpaRepository<UserAccount, Long> {

    @EntityGraph(attributePaths = {
            "employee",
            "role"
    })
    Optional<UserAccount> findByLoginAccount(String loginAccount);

    boolean existsByLoginAccount(String loginAccount);
}