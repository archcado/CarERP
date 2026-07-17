// package com.example.termproject.service;

// import com.example.termproject.entity.Documents;
// import com.example.termproject.repo.DocumentRepository;
// import org.springframework.beans.factory.annotation.Autowired;
// import org.springframework.stereotype.Service;
// import org.springframework.transaction.annotation.Transactional;

// import java.time.LocalDateTime;
// import java.util.List;

// @Service
// public class DocumentService {

//     @Autowired
//     private DocumentRepository documentRepository;

//    @Transactional
// public Documents createDocument(Documents document) {
//     // 1. 必填檢查：vehicleId 不能為空
//     if (document.getVehicleId() == null || document.getVehicleId().trim().isEmpty()) {
//         throw new IllegalArgumentException("錯誤：文件必須關聯一台車輛");
//     }

//     // 2. 判斷合約類型並進行關聯驗證
//     boolean hasCustomer = document.getCustomerId() != null && !document.getCustomerId().trim().isEmpty();
//     boolean hasOrder = document.getOrderId() != null && !document.getOrderId().trim().isEmpty();
//     boolean hasProcurement = document.getProcurementId() != null && !document.getProcurementId().trim().isEmpty();

//     // 邏輯規則：
//     // 情境 A (售車)：必須要有 customerId 與 orderId，且不能有 procurementId
//     // 情境 B (收車)：必須要有 procurementId，且不能有 customerId 與 orderId
    
//     if (hasProcurement) {
//         // 收車合約檢查
//         if (hasCustomer || hasOrder) {
//             throw new IllegalArgumentException("錯誤：收車合約不能填寫 customerId 或 orderId");
//         }
//     } else if (hasCustomer || hasOrder) {
//         // 售車合約檢查 (如果不是收車，就視為售車)
//         if (!hasCustomer || !hasOrder) {
//             throw new IllegalArgumentException("錯誤：售車合約必須同時填寫 customerId 與 orderId");
//         }
//     } else {
//         throw new IllegalArgumentException("錯誤：必須指定採購編號 (收車) 或客戶與訂單編號 (售車)");
//     }

//     // 3. 自動處理簽署時間
//     if (document.getSignDate() == null) {
//         document.setSignDate(LocalDateTime.now());
//     }

//     return documentRepository.saveAndFlush(document);
// }

//     @Transactional(readOnly = true)
//     public List<Documents> getDocumentsByOrderId(String orderId) {
//         return documentRepository.findByOrderId(orderId);
//     }
// }