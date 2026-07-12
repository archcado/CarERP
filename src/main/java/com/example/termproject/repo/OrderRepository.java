package com.example.termproject.repo;

import com.example.termproject.entity.Order;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface OrderRepository extends JpaRepository<Order, String> {
    // JpaRepository 已經內建了 save, findAll, findById, delete 等方法
}