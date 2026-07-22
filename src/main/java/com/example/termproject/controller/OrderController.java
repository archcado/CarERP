package com.example.termproject.controller;

import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.example.termproject.dto.AuthPrincipal;
import com.example.termproject.dto.OrderCreateRequestDTO;
import com.example.termproject.dto.OrderDetailDTO;
import com.example.termproject.dto.OrderListItemDTO;
import com.example.termproject.dto.OrderUpdateRequestDTO;
import com.example.termproject.entity.Orders;
import com.example.termproject.service.OrderService;

@RestController
@RequestMapping("/api/orders")
public class OrderController {

    @Autowired
    private OrderService orderService;

    @GetMapping
    public ResponseEntity<List<OrderListItemDTO>> getOrderList() {
        return ResponseEntity.ok(orderService.getOrderList());
    }

    @GetMapping("/customers/search")
    public ResponseEntity<List<Map<String, Object>>> searchCustomersForOrder(
            @RequestParam(required = false) String name) {
        return ResponseEntity.ok(orderService.searchCustomersForOrder(name));
    }

    @GetMapping("/{orderId}")
    public ResponseEntity<OrderDetailDTO> getOrderDetail(@PathVariable String orderId) {
        return ResponseEntity.ok(orderService.getOrderDetail(orderId));
    }

    @PostMapping
    public ResponseEntity<Map<String, String>> createOrder(
            @RequestBody OrderCreateRequestDTO request,
            Authentication authentication) {
        String currentEmployeeId = extractEmployeeId(authentication);
        Orders order = orderService.createOrder(request, currentEmployeeId);
        // order_id 是 MSSQL 計算欄位，Hibernate 不會回填；從 orderSeq 保證正確計算
        String resolvedOrderId = (order.getOrderId() != null)
                ? order.getOrderId()
                : String.format("ORD%03d", order.getOrderSeq());
        return ResponseEntity.ok(Map.of("orderId", resolvedOrderId));
    }

    @PutMapping("/{orderId}")
    public ResponseEntity<Orders> updateOrder(
            @PathVariable String orderId,
            @RequestBody OrderUpdateRequestDTO request,
            Authentication authentication) {
        String currentEmployeeId = extractEmployeeId(authentication);
        return ResponseEntity.ok(orderService.updateOrder(orderId, request, currentEmployeeId));
    }

    private String extractEmployeeId(Authentication authentication) {
        if (authentication != null
                && authentication.getPrincipal() instanceof AuthPrincipal principal) {
            return principal.employeeId();
        }
        return null;
    }

    @DeleteMapping("/{orderId}")
    public ResponseEntity<Void> deleteOrder(@PathVariable String orderId) {
        orderService.delete(orderId);
        return ResponseEntity.noContent().build();
    }
}