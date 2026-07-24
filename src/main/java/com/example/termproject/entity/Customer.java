package com.example.termproject.entity;

import java.math.BigDecimal;
import java.sql.Timestamp;

/**
 * 客戶資料實體（對應資料庫 customers 資料表的一筆資料）
 * 注意：欄位刻意採用底線命名（不是駝峰式），
 * 是為了讓 Jackson 序列化成 JSON 時，欄位名稱與前端使用的
 * customer_id / customer_status_id 等完全一致，避免破壞前端功能。
 */
public class Customer {

    private String customer_id;
    private Integer customer_status_id;
    private String customer_name;
    private String customer_email;
    private String customer_phone;
    private String customer_national_id;
    private String customer_type;
    private String customer_preferred_model;
    private BigDecimal customer_budget_min;
    private BigDecimal customer_budget_max;
    private Integer customer_preferred_year_from;
    private Integer customer_preferred_year_to;
    private String customer_preferred_color;
    private String customer_payment_method;
    private Boolean customer_loan_assistance_required;
    private Boolean customer_trade_in_required;
    private Integer source_id;
    private String customer_note;
    private Timestamp customer_created_at;
    private Integer customer_is_deleted;
    // 257
    private String display_status;
    // /257

    public String getCustomer_id() { return customer_id; }
    public void setCustomer_id(String customer_id) { this.customer_id = customer_id; }

    public Integer getCustomer_status_id() { return customer_status_id; }
    public void setCustomer_status_id(Integer customer_status_id) { this.customer_status_id = customer_status_id; }

    public String getCustomer_name() { return customer_name; }
    public void setCustomer_name(String customer_name) { this.customer_name = customer_name; }

    public String getCustomer_email() { return customer_email; }
    public void setCustomer_email(String customer_email) { this.customer_email = customer_email; }

    public String getCustomer_phone() { return customer_phone; }
    public void setCustomer_phone(String customer_phone) { this.customer_phone = customer_phone; }

    public String getCustomer_national_id() { return customer_national_id; }
    public void setCustomer_national_id(String customer_national_id) { this.customer_national_id = customer_national_id; }

    public String getCustomer_type() { return customer_type; }
    public void setCustomer_type(String customer_type) { this.customer_type = customer_type; }

    public String getCustomer_preferred_model() { return customer_preferred_model; }
    public void setCustomer_preferred_model(String customer_preferred_model) { this.customer_preferred_model = customer_preferred_model; }

    public BigDecimal getCustomer_budget_min() { return customer_budget_min; }
    public void setCustomer_budget_min(BigDecimal customer_budget_min) { this.customer_budget_min = customer_budget_min; }

    public BigDecimal getCustomer_budget_max() { return customer_budget_max; }
    public void setCustomer_budget_max(BigDecimal customer_budget_max) { this.customer_budget_max = customer_budget_max; }

    public Integer getCustomer_preferred_year_from() { return customer_preferred_year_from; }
    public void setCustomer_preferred_year_from(Integer customer_preferred_year_from) { this.customer_preferred_year_from = customer_preferred_year_from; }

    public Integer getCustomer_preferred_year_to() { return customer_preferred_year_to; }
    public void setCustomer_preferred_year_to(Integer customer_preferred_year_to) { this.customer_preferred_year_to = customer_preferred_year_to; }

    public String getCustomer_preferred_color() { return customer_preferred_color; }
    public void setCustomer_preferred_color(String customer_preferred_color) { this.customer_preferred_color = customer_preferred_color; }

    public String getCustomer_payment_method() { return customer_payment_method; }
    public void setCustomer_payment_method(String customer_payment_method) { this.customer_payment_method = customer_payment_method; }

    public Boolean getCustomer_loan_assistance_required() { return customer_loan_assistance_required; }
    public void setCustomer_loan_assistance_required(Boolean customer_loan_assistance_required) { this.customer_loan_assistance_required = customer_loan_assistance_required; }

    public Boolean getCustomer_trade_in_required() { return customer_trade_in_required; }
    public void setCustomer_trade_in_required(Boolean customer_trade_in_required) { this.customer_trade_in_required = customer_trade_in_required; }

    public Integer getSource_id() { return source_id; }
    public void setSource_id(Integer source_id) { this.source_id = source_id; }

    public String getCustomer_note() { return customer_note; }
    public void setCustomer_note(String customer_note) { this.customer_note = customer_note; }

    public Timestamp getCustomer_created_at() { return customer_created_at; }
    public void setCustomer_created_at(Timestamp customer_created_at) { this.customer_created_at = customer_created_at; }

    public Integer getCustomer_is_deleted() { return customer_is_deleted; }
    public void setCustomer_is_deleted(Integer customer_is_deleted) { this.customer_is_deleted = customer_is_deleted; }


// 258
    public String getDisplay_status() { return display_status; }
    public void setDisplay_status(String display_status) { this.display_status = display_status; }

// /258
}