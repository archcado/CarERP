package com.example.termproject.exception;


public class DocumentNotFoundException extends NotFoundException {
    public DocumentNotFoundException(String documentId) {
        super("找不到文件編號: " + documentId);
    }
}
