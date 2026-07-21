package com.example.termproject.service;

import java.util.ArrayList;
import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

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
        dto.setOrderId(order.getOrderId());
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
        


        // 補上
        dto.setCustomerId(order.getCustomerId());
        dto.setVehicleId(order.getVehicleId());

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
            dto.setOrderId(order.getOrderId());
            dto.setCreatedAt(order.getCreatedAt());
            dto.setTotalAmount(order.getTotalAmount());
            dto.setOrderStatus(order.getOrderStatus());
            dto.setCustomerName(customer.getCustomerName());
            dto.setEmployeeName(salesperson.getEmployee().getEmployeeName());
            dto.setLicensePlate(vehicle.getLicensePlate());

            // 查看合約：有沒有對應的文件
            documentRepository.findByOrderId(order.getOrderId())
                    .ifPresent(document -> dto.setDocumentId(document.getDocumentId()));

            result.add(dto);
        }

        return result;
    }

    @Autowired
    private CustomerForOrderRepository customerForOrderRepository;

    @Autowired
    private VehicleRepo vehicleRepo;

    @Transactional
    public Orders createOrder(OrderCreateRequestDTO dto) {
        CustomerForOrder customer = customerForOrderRepository.findByCustomerId(dto.getCustomerId())
                .orElseThrow(() -> new CustomerNotFoundException(dto.getCustomerId()));

        Orders order = new Orders();
        order.setCustomerId(dto.getCustomerId());
        order.setVehicleId(dto.getVehicleId());
        order.setSalespersonId(customer.getAssignedSalespersonId());
        order.setDepositAmount(dto.getDepositAmount());
        order.setTotalAmount(dto.getTotalAmount());
        order.setPaymentMethod(dto.getPaymentMethod());
        order.setDeliveryDate(dto.getDeliveryDate());
        order.setNote(dto.getNote());
        order.setOrderStatus(dto.getOrderStatus());

        orderRepository.saveAndFlush(order);

        if (dto.getOrderStatus() == OrderStatus.COMPLETED) {
            Vehicles vehicle = vehicleRepo.findByVehicleId(dto.getVehicleId())
                    .orElseThrow(() -> new VehicleNotFoundException(dto.getVehicleId()));
            vehicle.setCurrentStatus(VehicleStatus.SOLD);
            vehicleRepo.saveAndFlush(vehicle);
        }

        return order;
    }

    @Transactional
    public Orders updateOrder(String orderId, OrderUpdateRequestDTO dto) {
        Orders order = findEntityOrThrow(orderId);

        CustomerForOrder customer = customerForOrderRepository.findByCustomerId(dto.getCustomerId())
                .orElseThrow(() -> new CustomerNotFoundException(dto.getCustomerId()));

        order.setCustomerId(dto.getCustomerId());
        order.setVehicleId(dto.getVehicleId());
        order.setSalespersonId(customer.getAssignedSalespersonId());
        order.setDepositAmount(dto.getDepositAmount());
        order.setTotalAmount(dto.getTotalAmount());
        order.setPaymentMethod(dto.getPaymentMethod());
        order.setDeliveryDate(dto.getDeliveryDate());
        order.setNote(dto.getNote());
        order.setOrderStatus(dto.getOrderStatus());

        orderRepository.saveAndFlush(order);

        if (dto.getOrderStatus() == OrderStatus.COMPLETED) {
            Vehicles vehicle = vehicleRepo.findByVehicleId(dto.getVehicleId())
                    .orElseThrow(() -> new VehicleNotFoundException(dto.getVehicleId()));
            vehicle.setCurrentStatus(VehicleStatus.SOLD);
            vehicleRepo.saveAndFlush(vehicle);
        }

        return order;
    }

}
