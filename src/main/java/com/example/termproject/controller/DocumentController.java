// package com.example.termproject.controller;

// import com.example.termproject.entity.Documents;
// import com.example.termproject.service.DocumentService;
// import org.springframework.beans.factory.annotation.Autowired;
// import org.springframework.http.ResponseEntity;
// import org.springframework.web.bind.annotation.*;

// import java.util.List;

// @RestController
// @RequestMapping("/api/documents")
// public class DocumentController {

//     @Autowired
//     private DocumentService documentService;

//     @PostMapping
//     public ResponseEntity<Documents> createDocument(@RequestBody Documents document) {
//         return ResponseEntity.ok(documentService.createDocument(document));
//     }

//     @GetMapping("/order/{orderId}")
//     public ResponseEntity<List<Documents>> getDocumentsByOrderId(@PathVariable String orderId) {
//         return ResponseEntity.ok(documentService.getDocumentsByOrderId(orderId));
//     }
// }