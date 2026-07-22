package com.example.termproject.repo;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.OrderStatus;
import com.example.termproject.entity.Orders;
import com.example.termproject.entity.CustomerForOrder;

@Repository
public interface OrderRepository extends JpaRepository<Orders, Integer> {

    // 怎麼查到「訂單」這個資料

    // 情境1：訂單編號查詢->搜尋框，一對一
    // Orders->Entity，orderId->Entity內的變數名稱
    // 找單筆且防止找不到會出現 null的狀況，用 Optional<Orders> 包裝
    Optional<Orders> findByOrderId(String orderId);

    // 情境2：客戶姓名查詢->搜尋框，一對多
    // 用Query手寫查詢邏輯

    /*
     * 隱式連接（Implicit Join，用逗號隔開兩張表）
     * 
     * @Query("SELECT o FROM Orders o, CustomerForOrder c " +
     * "WHERE o.customerId = c.customerId " +
     * "AND c.customerName LIKE CONCAT('%', :customerName, '%')")
     * List<Orders> searchCustomerNameByCustomerForOrder(@Param("customerName")
     * String customerName);
     */

    // JOIN
    @Query("SELECT o FROM Orders o JOIN CustomerForOrder c ON o.customerId = c.customerId " +
            "WHERE c.customerName LIKE CONCAT('%', :customerName, '%')")
    List<Orders> orderSearchCustomerNameByCustomerForOrder(@Param("customerName") String customerName);

    // 情境3：業務姓名查詢->搜尋框(用id查，前端再改為姓名)，一對多
    List<Orders> findBySalespersonId(String salespersonId);

    // 情境4：訂單狀態查詢->搜尋框，一對多
    // OrderStatus 是 OrderStatus.java創造的具體型態
    List<Orders> findByOrderStatus(OrderStatus orderStatus);

    // 情景5：建立區間查詢->搜尋框，一對多
    // JPA 一看到 Between，就知道這在 SQL 裡需要兩個數值，所以用兩個變數接startDate/endDate
    List<Orders> findByCreatedAtBetween(LocalDateTime startDate, LocalDateTime endDate);

    // 查看訂單詳細資料->join 客戶/車輛/業務資料，一次撈出組成 OrderDetailDTO 用的原始資料
    @Query("SELECT o, c, v, s FROM Orders o " +
            "JOIN CustomerForOrder c ON o.customerId = c.customerId " +
            "JOIN Vehicles v ON o.vehicleId = v.vehicleId " +
            "JOIN Salesperson s ON o.salespersonId = s.salespersonId " +
            "WHERE o.orderId = :orderId")
    List<Object[]> findOrderDetailRawByOrderId(@Param("orderId") String orderId);
    
    // 查全部
    @Query("SELECT o, c, v, s FROM Orders o " +
            "JOIN CustomerForOrder c ON o.customerId = c.customerId " +
            "JOIN Vehicles v ON o.vehicleId = v.vehicleId " +
            "JOIN Salesperson s ON o.salespersonId = s.salespersonId")
    List<Object[]> findAllOrderListRaw();

    // 查詢某車輛是否被指定狀態的訂單佔用
    Optional<Orders> findFirstByVehicleIdAndOrderStatusIn(String vehicleId, List<OrderStatus> statuses);

}