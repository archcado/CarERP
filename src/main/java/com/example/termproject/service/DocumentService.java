package com.example.termproject.service;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import com.example.termproject.dto.DocumentProcurementCreateRequestDTO;
import com.example.termproject.dto.DocumentProcurementListItemDTO;
import com.example.termproject.dto.DocumentSalesCreateRequestDTO;
import com.example.termproject.dto.DocumentSalesListItemDTO;
import com.example.termproject.dto.FileUploadResponseDTO;
import com.example.termproject.entity.CustomerForOrder;
import com.example.termproject.entity.Documents;
import com.example.termproject.entity.Employees;
import com.example.termproject.entity.ProcurementForDocument;
import com.example.termproject.exception.DocumentNotFoundException;
import com.example.termproject.repo.DocumentRepository;

@Service
public class DocumentService {

    @Autowired
    private DocumentRepository documentRepository;

    private Documents findEntityOrThrow(String documentId) {
        return documentRepository.findByDocumentId(documentId)
                .orElseThrow(() -> new DocumentNotFoundException(documentId));
    }

    // 刪除文件
    @Transactional
    public void delete(String documentId) {
        Documents document = findEntityOrThrow(documentId);
        documentRepository.delete(document);
    }

    public List<DocumentSalesListItemDTO> getSalesList() {
        List<Object[]> rows = documentRepository.findAllSalesListRaw();
        List<DocumentSalesListItemDTO> result = new ArrayList<>();

        for (Object[] row : rows) {
            Documents document = (Documents) row[0];
            CustomerForOrder customer = (CustomerForOrder) row[1];
            Employees employee = (Employees) row[2];

            DocumentSalesListItemDTO dto = new DocumentSalesListItemDTO();
            dto.setOrderId(document.getOrderId());
            dto.setCreatedAt(document.getCreatedAt());
            dto.setCustomerName(customer.getCustomerName());
            dto.setEmployeeName(employee.getEmployeeName());
            dto.setDocumentId(document.getDocumentId());
            dto.setFilePath(document.getFilePath());
            dto.setCustomerSign(document.getCustomerSign());
            dto.setSaleSign(document.getSaleSign());

            result.add(dto);
        }

        return result;
    }

    public List<DocumentProcurementListItemDTO> getProcurementList() {
        List<Object[]> rows = documentRepository.findAllSellerListRaw();
        List<DocumentProcurementListItemDTO> result = new ArrayList<>();

        for (Object[] row : rows) {
            Documents document = (Documents) row[0];
            ProcurementForDocument procurement = (ProcurementForDocument) row[1];
            Employees employee = (Employees) row[2];

            DocumentProcurementListItemDTO dto = new DocumentProcurementListItemDTO();
            dto.setProcurementId(document.getProcurementId());
            dto.setCreatedAt(document.getCreatedAt());
            dto.setSellerName(procurement.getSellerName());
            dto.setEmployeeName(employee.getEmployeeName());
            dto.setDocumentId(document.getDocumentId());
            dto.setCustomerSign(document.getCustomerSign());
            dto.setSaleSign(document.getSaleSign());

            result.add(dto);
        }

        return result;
    }

    @Transactional
    public Documents createSalesDocument(DocumentSalesCreateRequestDTO dto) {
        Documents document = new Documents();
        document.setVehicleId(dto.getVehicleId());
        document.setCustomerId(dto.getCustomerId());
        document.setOrderId(dto.getOrderId());
        document.setEmployeeId(dto.getEmployeeId());
        document.setDocType(dto.getDocType());
        document.setFilePath(dto.getFilePath());
        document.setNote(dto.getNote());
        document.setSignDate(LocalDateTime.now());
        // customer_sign / sale_sign 初始為 null（待簽署）

        return documentRepository.saveAndFlush(document);
    }

    @Transactional
    public Documents createProcurementDocument(DocumentProcurementCreateRequestDTO dto) {
        Documents document = new Documents();
        document.setVehicleId(dto.getVehicleId());
        document.setProcurementId(dto.getProcurementId());
        document.setEmployeeId(dto.getEmployeeId());
        document.setDocType(dto.getDocType());
        document.setFilePath(dto.getFilePath());
        document.setNote(dto.getNote());
        document.setSignDate(LocalDateTime.now());
        // customer_sign / sale_sign 初始為 null（待簽署）

        return documentRepository.saveAndFlush(document);
    }

    public FileUploadResponseDTO uploadFile(MultipartFile file) throws IOException {
        String originalFilename = file.getOriginalFilename();
        String extension = originalFilename.substring(originalFilename.lastIndexOf('.'));
        String savedFilename = UUID.randomUUID() + extension;

        Path uploadPath = Paths.get("uploads/documents");
        Files.createDirectories(uploadPath);

        Path targetPath = uploadPath.resolve(savedFilename);
        file.transferTo(targetPath);

        FileUploadResponseDTO response = new FileUploadResponseDTO();
        response.setFilePath(targetPath.toString());
        return response;
    }

    /**
     * 上傳客戶簽名檔，更新 customer_sign
     */
    @Transactional
    public Documents uploadCustomerSign(String documentId, MultipartFile file) throws IOException {
        Documents document = findEntityOrThrow(documentId);
        String savedPath = saveSignatureFile(file);
        document.setCustomerSign(savedPath);
        return documentRepository.saveAndFlush(document);
    }

    /**
     * 上傳業務簽名檔，更新 sale_sign
     */
    @Transactional
    public Documents uploadSaleSign(String documentId, MultipartFile file) throws IOException {
        Documents document = findEntityOrThrow(documentId);
        String savedPath = saveSignatureFile(file);
        document.setSaleSign(savedPath);
        return documentRepository.saveAndFlush(document);
    }

    private String saveSignatureFile(MultipartFile file) throws IOException {
        String originalFilename = file.getOriginalFilename();
        String extension = originalFilename.substring(originalFilename.lastIndexOf('.'));
        String savedFilename = UUID.randomUUID() + extension;

        Path uploadPath = Paths.get("uploads/documents");
        Files.createDirectories(uploadPath);

        Path targetPath = uploadPath.resolve(savedFilename);
        file.transferTo(targetPath);
        return targetPath.toString();
    }

}