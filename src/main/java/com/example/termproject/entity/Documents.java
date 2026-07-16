package com.example.termproject.entity;

import java.time.LocalDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Entity
@Table (name = "documents")
@Data
@NoArgsConstructor
@AllArgsConstructor

public class Documents {

    @Id
    @GeneratedValue (strategy = GenerationType.IDENTITY)
    @Column (name = "document_seq")
    private Integer documentSeq;

    @Column (name = "document_id", nullable = false, insertable = false, updatable = false)
    private String documentId;

    @Column (name = "vehicle_id", length = 6)
    private String vehicleId;

    @Column (name = "customer_id", length = 6)
    private String customerId;

    @Column (name = "order_id", length = 6)
    private String orderId;

    @Column (name = "procurement_id", length = 6)
    private String procurementId;

    @Column (name = "employee_id", nullable = false, length = 6)
    private String employeeId;

    @Column (name = "doc_type", nullable = false, length = 50)
    private String docType;

    @Column (name = "file_path", nullable = false, length = 255)
    private String filePath;

    @Column (name = "note", length = 500)
    private String note;

    @Column (name = "created_at", nullable = false, insertable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column (name = "updated_at", nullable = false, insertable = false, updatable = false)
    private LocalDateTime updatedAt;

    @Column (name = "sign_date", nullable = false)
    private LocalDateTime signDate = LocalDateTime.now(); // 新增時自動抓取 Java 伺服器的當前時間

    @Column (name = "customer_sign", nullable = false)
    private Integer customerSign;

    @Column (name = "sale_sign", nullable = false)
    private Integer saleSign;

}