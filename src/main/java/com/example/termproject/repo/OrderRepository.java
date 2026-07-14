package com.example.termproject.repo;

import com.example.termproject.entity.Order;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface OrderRepository extends JpaRepository<Order, Integer> { 
    
    // 未來如果你想用 "ORD000000001" 這種字串來找訂單，就可以呼叫這個方法
    Optional<Order> findByOrderId(String orderId);
}