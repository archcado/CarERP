package com.example.termproject.repo;

<<<<<<< HEAD
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
=======
import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
>>>>>>> master
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.CustomerForOrder;

@Repository
public interface CustomerForOrderRepository extends JpaRepository<CustomerForOrder, Integer> {

    Optional<CustomerForOrder> findByCustomerId(String customerId);
<<<<<<< HEAD
=======

    @Query(value = """
            SELECT TOP 20
                c.customer_id   AS customerId,
                c.customer_name AS customerName,
                c.customer_phone AS phone,
                c.customer_email AS email,
                e.employee_name AS salespersonName
            FROM customers c
            LEFT JOIN salespersons sp ON sp.salesperson_id = c.assigned_salesperson_id
            LEFT JOIN employees e ON e.employee_id = sp.employee_id
            WHERE c.customer_is_deleted = 0
              AND c.customer_name LIKE CONCAT('%', :name, '%')
            ORDER BY c.customer_seq DESC
            """, nativeQuery = true)
    List<CustomerSearchProjection> searchForOrderByName(@Param("name") String name);

    interface CustomerSearchProjection {
        String getCustomerId();

        String getCustomerName();

        String getPhone();

        String getEmail();

        String getSalespersonName();
    }
>>>>>>> master
}