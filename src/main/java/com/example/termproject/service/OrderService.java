package com.example.termproject.service;

import com.example.termproject.entity.Order;
import com.example.termproject.repo.OrderRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Optional;
import org.springframework.transaction.annotation.Transactional; // 記得 import

@Service
public class OrderService {

    @Autowired
    private OrderRepository orderRepository;

    @Transactional(readOnly = true) // 查詢時設定 readOnly=true 可以優化效能
    public List<Order> getAllOrders() {
        return orderRepository.findAll();
    }

    @Transactional(readOnly = true)
    public Optional<Order> getOrderById(String orderId) {
        return orderRepository.findByOrderId(orderId);
    }

    @Transactional // 寫入時務必加上，確保交易完整性
    public Order createOrder(Order order) {
        return orderRepository.saveAndFlush(order);
    }
}