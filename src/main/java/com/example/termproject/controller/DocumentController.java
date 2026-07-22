package com.example.termproject.controller;

import java.io.IOException;
import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.security.core.annotation.AuthenticationPrincipal;

import com.example.termproject.dto.DocumentProcurementCreateRequestDTO;
import com.example.termproject.dto.DocumentAccessRequest;
import com.example.termproject.dto.DocumentProcurementListItemDTO;
import com.example.termproject.dto.DocumentSalesCreateRequestDTO;
import com.example.termproject.dto.DocumentSalesListItemDTO;
import com.example.termproject.dto.FileUploadResponseDTO;
import com.example.termproject.dto.AuthPrincipal;
import com.example.termproject.entity.Documents;
import com.example.termproject.service.DocumentService;

@RestController
@RequestMapping("/api/documents")
public class DocumentController {

    @Autowired
    private DocumentService documentService;

    @GetMapping("/sales")
    public ResponseEntity<List<DocumentSalesListItemDTO>> getSalesList() {
        return ResponseEntity.ok(documentService.getSalesList());
    }

    @GetMapping("/procurement")
    public ResponseEntity<List<DocumentProcurementListItemDTO>> getProcurementList() {
        return ResponseEntity.ok(documentService.getProcurementList());
    }

    @PostMapping("/sales")
    public ResponseEntity<Documents> createSalesDocument(@RequestBody DocumentSalesCreateRequestDTO request) {
        return ResponseEntity.ok(documentService.createSalesDocument(request));
    }

    @PostMapping("/procurement")
    public ResponseEntity<Documents> createProcurementDocument(
            @RequestBody DocumentProcurementCreateRequestDTO request) {
        return ResponseEntity.ok(documentService.createProcurementDocument(request));
    }

    @PostMapping("/{documentId}/authorize")
    public ResponseEntity<Void> authorizeDocumentAction(
            @PathVariable String documentId,
            @RequestBody DocumentAccessRequest request,
            @AuthenticationPrincipal AuthPrincipal principal) {
        documentService.assertDocumentAccess(documentId, request.employeeId(), principal);
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/{documentId}")
    public ResponseEntity<Void> deleteDocument(
            @PathVariable String documentId,
            @RequestParam String employeeId,
            @AuthenticationPrincipal AuthPrincipal principal) {
        documentService.delete(documentId, employeeId, principal);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/upload")
    public ResponseEntity<FileUploadResponseDTO> uploadFile(@RequestParam("file") MultipartFile file)
            throws IOException {
        return ResponseEntity.ok(documentService.uploadFile(file));
    }
}
