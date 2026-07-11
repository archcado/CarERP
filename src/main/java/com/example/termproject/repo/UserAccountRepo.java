package com.example.termproject.repo;

import com.example.termproject.entity.UserAccount;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
@Repository
public interface UserAccountRepo extends JpaRepository<UserAccount, Integer> {

    Optional<UserAccount> findByAccountId(String accountId);

    Optional<UserAccount> findByLoginAccount(String loginAccount);

    Optional<UserAccount> findByLoginAccountAndPasswordHashAndAccountStatus(
            String loginAccount,
            String passwordHash,
            String accountStatus
    );

    boolean existsByLoginAccount(String loginAccount);
}