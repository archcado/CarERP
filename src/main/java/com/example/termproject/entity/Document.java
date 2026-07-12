package com.example.termproject.entity;

import jakarta.persistence.*;
import lombok.Data;
import java.time.LocalDateTime;
import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

@Entity
@Table(name = "documents")
@Data
public class Document {
    @Id
    private String documentId; // 對應 [document_id]

    private String vehicleId;
    private String customerId;
    private String orderId;
    private String procurementId;
    private String employeeId;
    
    @Column(name = "doc_type") // 修正欄位名稱對應
    private String docType;
    
    @Column(name = "file_path")
    private String filePath;
    
    private String note;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;
    private LocalDateTime signDate;
    private Integer customerSign;
    private Integer saleSign;

    // 關聯到訂單 (用於前端顯示)
    @OneToOne
    @JoinColumn(name = "order_id", insertable = false, updatable = false)
    @JsonIgnoreProperties("document") 
    private Order order;
}