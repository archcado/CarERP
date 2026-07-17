package com.example.termproject.repo;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.example.termproject.entity.Documents;

@Repository
public interface DocumentRepository extends JpaRepository<Documents, Integer> { 
    
   // 怎麼查到「收車文件」這個資料

   // 情境1：採購編號查詢->搜尋框，一對一

   // 情境2：車主查詢->搜尋框，一對多(一個人可以賣好幾輛車)

   // 情境3：採購人員查詢->搜尋框，一對多

   // 情境4：建立區間查詢->搜尋框，一對多





   // 怎麼查到「售車文件」這個資料

   // 情境1：訂單編號查詢->搜尋框，一對一

   // 情境2：客戶查詢->搜尋框，一對多(一個人可以買好幾輛車)

   // 情境3：業務人員查詢->搜尋框，一對多

   // 情境4：建立區間查詢->搜尋框，一對多
}