package com.example.termproject.repo;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.Documents;

@Repository
public interface DocumentRepository extends JpaRepository<Documents, Integer> {

        // 怎麼查到「收車文件」這個資料

        // 情境1：採購編號查詢->搜尋框，一對一
        Optional<Documents> findByProcurementId(String procurementId);

        // 情境2：車主姓名查詢->搜尋框，一對多(一個人可以賣好幾輛車)
        @Query("SELECT d FROM Documents d JOIN ProcurementForDocument p ON d.procurementId = p.procurementId " +
                        "WHERE p.sellerName LIKE CONCAT('%', :sellerName, '%')")
        List<Documents> documentSearchSellerNameByProcurementForDocument(@Param("sellerName") String sellerName);

        // 怎麼查訂單編號(搜尋框、刪除要知道文件編號)
        Optional<Documents> findByDocumentId(String documentId);

        // 怎麼查到「售車文件」這個資料

        // 情境1：訂單編號查詢->搜尋框，一對一
        Optional<Documents> findByOrderId(String orderId);

        // 情境2：客戶查詢->搜尋框，一對多(一個人可以買好幾輛車)
        @Query("SELECT d FROM Documents d JOIN CustomerForOrder c ON d.customerId = c.customerId " +
                        "WHERE c.customerName LIKE CONCAT('%', :customerName, '%')")
        List<Documents> documentSearchCustomerNameByCustomerForOrder(@Param("customerName") String customerName);

        // 收車&售車共用查詢

        // 情境3：經辦人員查詢 (收/售車共用)，一對多(業務/採購)
        // 下拉式選單(用id查，前端再改為姓名)
        List<Documents> findByEmployeeIdAndDocType(String employeeId, String docType);

        // 情境4：建立區間查詢 (收/售車共用)，一對多
        List<Documents> findByCreatedAtBetweenAndDocType(LocalDateTime startDate, LocalDateTime endDate,
                        String docType);

        @Query("SELECT d, c, e FROM Documents d " +
                        "JOIN CustomerForOrder c ON d.customerId = c.customerId " +
                        "JOIN Orders o ON d.orderId = o.orderId " +
                        "JOIN Salesperson sp ON o.salespersonId = sp.salespersonId " +
                        "JOIN Employees e ON sp.employeeId = e.employeeId " +
                        "WHERE d.orderId IS NOT NULL")
        List<Object[]> findAllSalesListRaw();

        @Query("SELECT d, p, e FROM Documents d " +
                        "JOIN ProcurementForDocument p ON d.procurementId = p.procurementId " +
                        "JOIN Employees e ON p.buyerEmployeeId = e.employeeId " +
                        "WHERE d.procurementId IS NOT NULL")
        List<Object[]> findAllSellerListRaw();
}