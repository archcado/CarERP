package com.example.termproject.service;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.example.termproject.dto.OrderCreateRequestDTO;
import com.example.termproject.dto.OrderDetailDTO;
import com.example.termproject.dto.OrderListItemDTO;
import com.example.termproject.dto.OrderUpdateRequestDTO;
import com.example.termproject.entity.CustomerForOrder;
import com.example.termproject.entity.OrderStatus;
import com.example.termproject.entity.Orders;
import com.example.termproject.entity.Salesperson;
import com.example.termproject.entity.VehicleStatus;
import com.example.termproject.entity.Vehicles;
import com.example.termproject.exception.CustomerNotFoundException;
import com.example.termproject.exception.OrderNotFoundException;
import com.example.termproject.exception.VehicleNotFoundException;
import com.example.termproject.repo.CustomerForOrderRepository;
import com.example.termproject.repo.DocumentRepository;
import com.example.termproject.repo.OrderRepository;
import com.example.termproject.repo.SalespersonRepo;
import com.example.termproject.repo.VehicleRepo;

@Service
public class OrderService {
    @Autowired
    private OrderRepository orderRepository;

    // 查詢+判斷null+丟例外
    private Orders findEntityOrThrow(String orderId) {
        return orderRepository.findByOrderId(orderId)
                .orElseThrow(() -> new OrderNotFoundException(orderId));
    }

    // 刪除訂單
    @Transactional
    public void delete(String orderId) {
        Orders orders = findEntityOrThrow(orderId);
        if (orders.getOrderStatus() == OrderStatus.COMPLETED) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "已成交的訂單不可刪除，請先將訂單狀態改為已取消");
        }
        orderRepository.delete(orders);
    }

    // 方法簽名 + 拿到查詢結果
    public OrderDetailDTO getOrderDetail(String orderId) {
        List<Object[]> rows = orderRepository.findOrderDetailRawByOrderId(orderId);
        if (rows.isEmpty()) {
            throw new OrderNotFoundException(orderId);
        }
        Object[] row = rows.get(0);
        
        // 轉型成正確的類別
        Orders order = (Orders) row[0];
        CustomerForOrder customer = (CustomerForOrder) row[1];
        Vehicles vehicle = (Vehicles) row[2];
        Salesperson salesperson = (Salesperson) row[3];

        // 建立一個空的 DTO，欄位填進去
        OrderDetailDTO dto = new OrderDetailDTO();
        // order_id 是 MSSQL 計算欄位，以 orderSeq 當備用
        String resolvedId = order.getOrderId() != null
                ? order.getOrderId()
                : String.format("ORD%03d", order.getOrderSeq());
        dto.setOrderId(resolvedId);
        dto.setCreatedAt(order.getCreatedAt());
        dto.setTotalAmount(order.getTotalAmount());
        dto.setDepositAmount(order.getDepositAmount());
        dto.setPaymentMethod(order.getPaymentMethod());
        dto.setDeliveryDate(order.getDeliveryDate());
        dto.setNote(order.getNote());
        dto.setOrderStatus(order.getOrderStatus());

        // 客戶資料
        dto.setCustomerName(customer.getCustomerName());
        dto.setCustomerPhone(customer.getCustomerPhone());
        dto.setCustomerEmail(customer.getCustomerEmail());
        dto.setCustomerNationalId(customer.getCustomerNationalId());

        // 業務姓名
        dto.setEmployeeName(salesperson.getEmployee().getEmployeeName());

        // 車輛資料
        dto.setLicensePlate(vehicle.getLicensePlate());
        dto.setModelName(vehicle.getModelName());
        dto.setColor(vehicle.getColor());
        dto.setManufactureYear(vehicle.getManufactureYear());
        dto.setMileage(vehicle.getMileage());
        dto.setDisplacement(vehicle.getDisplacement());
        dto.setVin(vehicle.getVin());
        dto.setBrand(vehicle.getBrand());
        dto.setSuggestedPrice(vehicle.getSuggestedPrice());
        


        // 補上
        dto.setCustomerId(order.getCustomerId());
        dto.setVehicleId(order.getVehicleId());

        // 合約文件資訊
        documentRepository.findByOrderId(orderId).ifPresent(doc -> {
            dto.setDocumentId(doc.getDocumentId());
            dto.setCustomerSign(doc.getCustomerSign());
            dto.setSaleSign(doc.getSaleSign());
        });

        return dto;
    }

    @Autowired
    private DocumentRepository documentRepository;

    public List<OrderListItemDTO> getOrderList() {
        List<Object[]> rows = orderRepository.findAllOrderListRaw();
        List<OrderListItemDTO> result = new ArrayList<>();

        for (Object[] row : rows) {
            Orders order = (Orders) row[0];
            CustomerForOrder customer = (CustomerForOrder) row[1];
            Vehicles vehicle = (Vehicles) row[2];
            Salesperson salesperson = (Salesperson) row[3];

            OrderListItemDTO dto = new OrderListItemDTO();
            // order_id 是 MSSQL 計算欄位，Hibernate 少數情況不回填，以 orderSeq 當備用
            String resolvedId = order.getOrderId() != null
                    ? order.getOrderId()
                    : String.format("ORD%03d", order.getOrderSeq());
            dto.setOrderId(resolvedId);
            dto.setCreatedAt(order.getCreatedAt());
            dto.setTotalAmount(order.getTotalAmount());
            dto.setOrderStatus(order.getOrderStatus());
            dto.setCustomerName(customer.getCustomerName());
            dto.setEmployeeName(salesperson.getEmployee().getEmployeeName());
            dto.setLicensePlate(vehicle.getLicensePlate());

            // 查看合約：有沒有對應的文件
            documentRepository.findByOrderId(order.getOrderId())
                    .ifPresent(document -> {
                        dto.setDocumentId(document.getDocumentId());
                        dto.setFilePath(document.getFilePath());
                    });

            result.add(dto);
        }

        return result;
    }

    @Autowired
    private CustomerForOrderRepository customerForOrderRepository;

    @Autowired
    private VehicleRepo vehicleRepo;

    @Autowired
    private SalespersonRepo salespersonRepo;

    public List<Map<String, Object>> searchCustomersForOrder(String name) {
        if (name == null || name.trim().isEmpty()) {
            return List.of();
        }

        String normalizedName = name.trim();
        List<CustomerForOrderRepository.CustomerSearchProjection> rows =
                customerForOrderRepository.searchForOrderByName(normalizedName);

        List<Map<String, Object>> result = new ArrayList<>();
        for (CustomerForOrderRepository.CustomerSearchProjection row : rows) {
            Map<String, Object> item = new HashMap<>();
            item.put("customerId", row.getCustomerId());
            item.put("customerName", row.getCustomerName());
            item.put("phone", row.getPhone());
            item.put("email", row.getEmail());
            item.put("salespersonName", row.getSalespersonName());
            result.add(item);
        }
        return result;
    }

    /** 對應客戶的指派業務，若無則從登入者的 employeeId 找對應業務山 */
    private String resolveSalespersonId(CustomerForOrder customer, String currentEmployeeId) {
        String salespersonId = customer.getAssignedSalespersonId();
        if (salespersonId == null && currentEmployeeId != null) {
            salespersonId = salespersonRepo.findByEmployeeId(currentEmployeeId)
                    .map(Salesperson::getSalespersonId)
                    .orElse(null);
        }
        if (salespersonId == null) {
            throw new ResponseStatusException(
                    HttpStatus.UNPROCESSABLE_ENTITY,
                    "客戶尚未指派業務，請先在客戶資料中設定負責業務");
        }
        return salespersonId;
    }

    /**
     * 訂單狀態決定訂金欄位規則：
     * 待處理(PENDING) 尚未收訂金 -> 強制為 0；已成交(COMPLETED) 一定要有收到訂金 -> 不可為 0 或空白
     */
    private BigDecimal resolveDepositAmount(OrderStatus status, BigDecimal requestedDeposit) {
        if (status == OrderStatus.PENDING) {
            return BigDecimal.ZERO;
        }
        if (status == OrderStatus.COMPLETED) {
            if (requestedDeposit == null || requestedDeposit.compareTo(BigDecimal.ZERO) <= 0) {
                throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY, "訂單已成交，必須填寫已付訂金");
            }
            return requestedDeposit;
        }
        return requestedDeposit != null ? requestedDeposit : BigDecimal.ZERO;
    }

    @Transactional
    public Orders createOrder(OrderCreateRequestDTO dto, String currentEmployeeId) {
        CustomerForOrder customer = customerForOrderRepository.findByCustomerId(dto.getCustomerId())
                .orElseThrow(() -> new CustomerNotFoundException(dto.getCustomerId()));

        Orders order = new Orders();
        order.setCustomerId(dto.getCustomerId());
        order.setVehicleId(dto.getVehicleId());
        order.setSalespersonId(resolveSalespersonId(customer, currentEmployeeId));
        order.setDepositAmount(resolveDepositAmount(dto.getOrderStatus(), dto.getDepositAmount()));
        order.setTotalAmount(dto.getTotalAmount());
        order.setPaymentMethod(dto.getPaymentMethod());
        order.setDeliveryDate(dto.getDeliveryDate());
        order.setNote(dto.getNote());
        order.setOrderStatus(dto.getOrderStatus());

        orderRepository.saveAndFlush(order);
        // order_id 是 MSSQL 計算欄位，saveAndFlush 後不會自動回填，從 orderSeq 補算
        if (order.getOrderId() == null && order.getOrderSeq() != null) {
            order.setOrderId(String.format("ORD%03d", order.getOrderSeq()));
        }

        if (dto.getOrderStatus() == OrderStatus.COMPLETED) {
            Vehicles vehicle = vehicleRepo.findByVehicleId(dto.getVehicleId())
                    .orElseThrow(() -> new VehicleNotFoundException(dto.getVehicleId()));
            vehicle.setCurrentStatus(VehicleStatus.SOLD);
            vehicleRepo.saveAndFlush(vehicle);
        }

        return order;
    }

    private boolean isLockedForEdit(Orders order) {
        return order.getOrderStatus() == OrderStatus.COMPLETED
                && documentRepository.findByOrderId(order.getOrderId()).isPresent();
    }

    @Transactional
    public Orders updateOrder(String orderId, OrderUpdateRequestDTO dto, String currentEmployeeId) {
        Orders order = findEntityOrThrow(orderId);

        if (isLockedForEdit(order)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "已成交且合約已建檔的訂單不可編輯");
        }

        CustomerForOrder customer = customerForOrderRepository.findByCustomerId(dto.getCustomerId())
                .orElseThrow(() -> new CustomerNotFoundException(dto.getCustomerId()));

        if (dto.getCustomerName() != null && !dto.getCustomerName().isBlank()) {
            customer.setCustomerName(dto.getCustomerName());
            customerForOrderRepository.saveAndFlush(customer);
        }

        order.setCustomerId(dto.getCustomerId());
        order.setVehicleId(dto.getVehicleId());
        order.setSalespersonId(resolveSalespersonId(customer, currentEmployeeId));
        order.setDepositAmount(resolveDepositAmount(dto.getOrderStatus(), dto.getDepositAmount()));
        order.setTotalAmount(dto.getTotalAmount());
        order.setPaymentMethod(dto.getPaymentMethod());
        order.setDeliveryDate(dto.getDeliveryDate());
        order.setNote(dto.getNote());
        order.setOrderStatus(dto.getOrderStatus());

        orderRepository.saveAndFlush(order);

        if (dto.getOrderStatus() == OrderStatus.COMPLETED) {
            // 收訂金當下即鎖為已售出；合約簽署時 DocumentService 會再次確保寫入已售出
            Vehicles vehicle = vehicleRepo.findByVehicleId(dto.getVehicleId())
                    .orElseThrow(() -> new VehicleNotFoundException(dto.getVehicleId()));
            vehicle.setCurrentStatus(VehicleStatus.SOLD);
            vehicleRepo.saveAndFlush(vehicle);
        } else if (dto.getOrderStatus() == OrderStatus.CANCELLED) {
            // 訂單取消 -> 車輛釋放回可販售
            Vehicles vehicle = vehicleRepo.findByVehicleId(dto.getVehicleId())
                    .orElseThrow(() -> new VehicleNotFoundException(dto.getVehicleId()));
            vehicle.setCurrentStatus(VehicleStatus.STOCK);
            vehicleRepo.saveAndFlush(vehicle);
        }
        // 待處理(PENDING)：不動車輛狀態 -> 若車輛先前已因成交鎖為已售出，改回待處理不會釋放車輛

        return order;
    }

}
