package com.example.termproject.controller;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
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
import com.example.termproject.exception.DocumentNotFoundException;
import com.example.termproject.repo.DocumentRepository;
import com.example.termproject.service.DocumentService;

@RestController
@RequestMapping("/api/documents")
public class DocumentController {

    @Autowired
    private DocumentService documentService;

    @Autowired
    private DocumentRepository documentRepository;

    @GetMapping("/sales")
    public ResponseEntity<List<DocumentSalesListItemDTO>> getSalesList() {
        return ResponseEntity.ok(documentService.getSalesList());
    }

    @GetMapping("/procurement")
    public ResponseEntity<List<DocumentProcurementListItemDTO>> getProcurementList() {
        return ResponseEntity.ok(documentService.getProcurementList());
    }

    @PostMapping("/sales")
    public ResponseEntity<Map<String, String>> createSalesDocument(@RequestBody DocumentSalesCreateRequestDTO request) {
        Documents doc = documentService.createSalesDocument(request);
        // document_id 是 MSSQL 計算欄位，Hibernate 不會回填；從 documentSeq 保證正確計算
        String resolvedDocId = (doc.getDocumentId() != null)
                ? doc.getDocumentId()
                : String.format("DOC%03d", doc.getDocumentSeq());
        return ResponseEntity.ok(Map.of("documentId", resolvedDocId));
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

    /** 上傳客戶簽名檔：POST /api/documents/{documentId}/customer-sign */
    @PostMapping("/{documentId}/customer-sign")
    public ResponseEntity<Documents> uploadCustomerSign(
            @PathVariable String documentId,
            @RequestParam("file") MultipartFile file) throws IOException {
        return ResponseEntity.ok(documentService.uploadCustomerSign(documentId, file));
    }

    /** 上傳業務簽名檔：POST /api/documents/{documentId}/sale-sign */
    @PostMapping("/{documentId}/sale-sign")
    public ResponseEntity<Documents> uploadSaleSign(
            @PathVariable String documentId,
            @RequestParam("file") MultipartFile file) throws IOException {
        return ResponseEntity.ok(documentService.uploadSaleSign(documentId, file));
    }

    /** 取得合約簽名圖片：GET /api/documents/{documentId}/customer-sign/image */
    @GetMapping("/{documentId}/customer-sign/image")
    public ResponseEntity<byte[]> getCustomerSignImage(@PathVariable String documentId) throws IOException {
        Documents doc = documentRepository.findByDocumentId(documentId)
                .orElseThrow(() -> new DocumentNotFoundException(documentId));
        if (doc.getCustomerSign() == null) return ResponseEntity.notFound().build();
        return serveImageFile(doc.getCustomerSign());
    }

    /** 取得業務簽名圖片：GET /api/documents/{documentId}/sale-sign/image */
    @GetMapping("/{documentId}/sale-sign/image")
    public ResponseEntity<byte[]> getSaleSignImage(@PathVariable String documentId) throws IOException {
        Documents doc = documentRepository.findByDocumentId(documentId)
                .orElseThrow(() -> new DocumentNotFoundException(documentId));
        if (doc.getSaleSign() == null) return ResponseEntity.notFound().build();
        return serveImageFile(doc.getSaleSign());
    }

    /** 取得合約文件（PDF/圖片）：GET /api/documents/{documentId}/file */
    @GetMapping("/{documentId}/file")
    public ResponseEntity<byte[]> getDocumentFile(@PathVariable String documentId) throws IOException {
        Documents doc = documentRepository.findByDocumentId(documentId)
                .orElseThrow(() -> new DocumentNotFoundException(documentId));
        String fp = doc.getFilePath();
        if (fp == null || fp.equals("ONLINE")) return ResponseEntity.notFound().build();
        Path path = Paths.get(fp);
        if (!Files.exists(path)) return ResponseEntity.notFound().build();
        byte[] bytes = Files.readAllBytes(path);
        String name = path.getFileName().toString().toLowerCase();
        MediaType mt;
        if (name.endsWith(".pdf")) mt = MediaType.APPLICATION_PDF;
        else if (name.endsWith(".png")) mt = MediaType.IMAGE_PNG;
        else mt = MediaType.IMAGE_JPEG;
        return ResponseEntity.ok()
                .contentType(mt)
                .header("Content-Disposition", "inline; filename=\"" + path.getFileName() + "\"")
                .body(bytes);
    }

    private ResponseEntity<byte[]> serveImageFile(String filePath) throws IOException {
        Path path = Paths.get(filePath);
        if (!Files.exists(path)) return ResponseEntity.notFound().build();
        byte[] bytes = Files.readAllBytes(path);
        String name = path.getFileName().toString().toLowerCase();
        MediaType mt = name.endsWith(".png") ? MediaType.IMAGE_PNG : MediaType.IMAGE_JPEG;
        return ResponseEntity.ok().contentType(mt).body(bytes);
    }
}
