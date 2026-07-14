package com.example.termproject.entity;

import jakarta.persistence.*;
import lombok.Data;
import org.hibernate.annotations.Generated; // ✨ 1. 加入此 import
import java.time.LocalDateTime;

@Entity
@Table(name = "documents")
@Data
public class Document {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "document_seq")
    private Integer documentSeq;

    // ✨ 2. 在 document_id 上加上 @Generated
    @Generated
    @Column(name = "document_id", insertable = false, updatable = false)
    private String documentId;

    @Column(name = "vehicle_id", length = 6)
    private String vehicleId;

    @Column(name = "customer_id", length = 6)
    private String customerId;

    @Column(name = "order_id", length = 12)
    private String orderId;

    @Column(name = "procurement_id", length = 12)
    private String procurementId;

    @Column(name = "employee_id", nullable = false, length = 6)
    private String employeeId;

    @Column(name = "doc_type", nullable = false, length = 50)
    private String docType;

    @Column(name = "file_path", nullable = false, length = 255)
    private String filePath;

    @Column(name = "note", length = 500)
    private String note;

    @Column(name = "sign_date", nullable = false)
    private LocalDateTime signDate;

    @Column(name = "customer_sign", nullable = false)
    private Integer customerSign;

    @Column(name = "sale_sign", nullable = false)
    private Integer saleSign;

    // ✨ 3. 在 createdAt/updatedAt 上加上 @Generated
    @Generated
    @Column(name = "created_at", insertable = false, updatable = false)
    private LocalDateTime createdAt;

    @Generated
    @Column(name = "updated_at", insertable = false, updatable = false)
    private LocalDateTime updatedAt;
}