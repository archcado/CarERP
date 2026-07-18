package com.example.termproject.repo;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.CustomerForOrder;

@Repository
public interface CustomerForOrderRepository extends JpaRepository<CustomerForOrder, Integer> {

    Optional<CustomerForOrder> findByCustomerId(String customerId);
}