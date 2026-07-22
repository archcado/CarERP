package com.example.termproject.entity;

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
@Table(name = "procurements")
@Data
@NoArgsConstructor
@AllArgsConstructor

public class ProcurementForDocument {

    @Id
    @GeneratedValue (strategy = GenerationType.IDENTITY)
    @Column(name = "procurement_seq")
    private Long procurementSeq;

    @Column(name= "procurement_id",insertable = false, updatable = false, length = 12)
    private String procurementId;

    @Column(name = "seller_name",nullable = false, length = 100)
    private String sellerName;

<<<<<<< HEAD

=======
    @Column(name = "buyer_employee_id", length = 6)
    private String buyerEmployeeId;
>>>>>>> master

}
