package com.example.termproject.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.when;

import java.time.LocalDateTime;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InOrder;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.example.termproject.dto.CreateCustomerAssignmentRequest;
import com.example.termproject.dto.CustomerAssignmentResponse;
import com.example.termproject.dto.ReassignCustomerRequest;
import com.example.termproject.repo.CustomerAssignmentRepository;

@ExtendWith(MockitoExtension.class)
class CustomerAssignmentServiceTest {

    @Mock
    private CustomerAssignmentRepository repository;

    private CustomerAssignmentService service;

    @BeforeEach
    void setUp() {
        service = new CustomerAssignmentService(repository);
    }

    @Test
    void initialAssignmentSynchronizesCustomerAssignee() {
        CustomerAssignmentResponse saved = assignment(
                "A001", "C001", "S001", true);
        when(repository.customerExists("C001")).thenReturn(true);
        when(repository.salespersonAcceptsAssignments("S001")).thenReturn(true);
        when(repository.assignmentSourceExists("manager")).thenReturn(true);
        when(repository.findCurrentByCustomerId("C001"))
                .thenReturn(Optional.empty());
        when(repository.insert("C001", "S001", "manager", null))
                .thenReturn("A001");
        when(repository.updateCustomerAssignee("C001", "S001"))
                .thenReturn(1);
        when(repository.findById("A001")).thenReturn(Optional.of(saved));

        CustomerAssignmentResponse result = service.createAssignment(
                new CreateCustomerAssignmentRequest(
                        "C001", "S001", "manager", null));

        assertEquals("S001", result.salespersonId());
        InOrder order = inOrder(repository);
        order.verify(repository).insert("C001", "S001", "manager", null);
        order.verify(repository).updateCustomerAssignee("C001", "S001");
    }

    @Test
    void reassignmentUpdatesCustomerAssignee() {
        CustomerAssignmentResponse current = assignment(
                "A001", "C001", "S001", true);
        CustomerAssignmentResponse saved = assignment(
                "A002", "C001", "S002", true);
        when(repository.findById("A001"))
                .thenReturn(Optional.of(current));
        when(repository.salespersonAcceptsAssignments("S002")).thenReturn(true);
        when(repository.endCurrentAssignment("A001", "工作負載調整"))
                .thenReturn(1);
        when(repository.findDefaultAssignmentSourceCode())
                .thenReturn(Optional.of("manualAdjust"));
        when(repository.insert(
                "C001",
                "S002",
                "manualAdjust",
                "重新分配：工作負載調整"))
                .thenReturn("A002");
        when(repository.updateCustomerAssignee("C001", "S002"))
                .thenReturn(1);
        when(repository.findById("A002")).thenReturn(Optional.of(saved));

        CustomerAssignmentResponse result = service.reassignCustomer(
                "A001",
                new ReassignCustomerRequest("S002", "工作負載調整"));

        assertEquals("S002", result.salespersonId());
        InOrder order = inOrder(repository);
        order.verify(repository).endCurrentAssignment(
                "A001", "工作負載調整");
        order.verify(repository).insert(
                "C001",
                "S002",
                "manualAdjust",
                "重新分配：工作負載調整");
        order.verify(repository).updateCustomerAssignee("C001", "S002");
    }

    private CustomerAssignmentResponse assignment(
            String assignmentId,
            String customerId,
            String salespersonId,
            boolean current) {
        return new CustomerAssignmentResponse(
                assignmentId,
                customerId,
                "測試客戶",
                salespersonId,
                "測試業務",
                "manager",
                LocalDateTime.of(2026, 7, 27, 10, 0),
                null,
                current,
                null);
    }
}
