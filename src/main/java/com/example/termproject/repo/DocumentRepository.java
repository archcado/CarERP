package com.example.termproject.repo;

import com.example.termproject.entity.Documents;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface DocumentRepository extends JpaRepository<Documents, Integer> { 
    
    // 透過訂單 ID 查詢該訂單下的所有文件
    List<Documents> findByOrderId(String orderId);
}