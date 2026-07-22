package com.example.termproject.repo;

import com.example.termproject.entity.Role;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface RoleRepo extends JpaRepository<Role, Byte> {

    Optional<Role> findByRoleCode(String roleCode);

    Optional<Role> findByRoleCodeAndActiveTrue(String roleCode);

    Optional<Role> findByRoleName(String roleName);

    boolean existsByRoleName(String roleName);
}
