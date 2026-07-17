"use strict";

/**
 * 採購與帳務唯讀 API Service。
 *
 * 本檔只負責 HTTP、錯誤解析與常見回傳包裝解開；
 * 各頁面的欄位轉換仍由頁面 Adapter 負責。
 */
(function registerAccountingApiService(global) {
  const API_BASE_URL = "/api";

  async function requestJson(path, options = {}) {
    const response = await fetch(`${API_BASE_URL}${path}`, {
      cache: "no-store",
      credentials: "same-origin",
      ...options,
      headers: {
        Accept: "application/json",
        ...(options.body ? { "Content-Type": "application/json" } : {}),
        ...(options.headers ?? {}),
      },
    });

    if (!response.ok) {
      throw await createApiError(response, path);
    }

    if (response.status === 204) {
      return null;
    }

    const contentType = response.headers.get("content-type") ?? "";
    if (!contentType.includes("application/json")) {
      return response.text();
    }

    return response.json();
  }

  async function createApiError(response, path) {
    let message = `API 請求失敗：HTTP ${response.status}`;
    let payload = null;

    try {
      payload = await response.json();
      message =
        payload?.message ??
        payload?.error ??
        payload?.detail ??
        message;
    } catch {
      try {
        const text = await response.text();
        if (text.trim()) {
          message = text.trim();
        }
      } catch {
        // 保留預設錯誤訊息。
      }
    }

    const error = new Error(message);
    error.name = "AccountingApiError";
    error.status = response.status;
    error.path = path;
    error.payload = payload;
    return error;
  }

  function unwrap(payload) {
    if (payload == null) {
      return payload;
    }

    if (Array.isArray(payload)) {
      return payload;
    }

    for (const key of ["data", "content", "items", "result", "records"]) {
      if (payload[key] !== undefined) {
        return payload[key];
      }
    }

    return payload;
  }

  function asArray(payload) {
    const value = unwrap(payload);
    return Array.isArray(value) ? value : value == null ? [] : [value];
  }

  function asObject(payload) {
    const value = unwrap(payload);
    return value && typeof value === "object" && !Array.isArray(value)
      ? value
      : null;
  }

  global.AccountingApiService = Object.freeze({
    async getProcurements() {
      return asArray(await requestJson("/procurements"));
    },

    async getProcurementById(procurementId) {
      return asObject(
        await requestJson(
          `/procurements/${encodeURIComponent(procurementId)}`,
        ),
      );
    },

    async getPurchaseAccounting() {
      return asArray(await requestJson("/accounting/purchases"));
    },

    async getPurchaseAccountingById(accountingPurchaseId) {
      return asObject(
        await requestJson(
          `/accounting/purchases/${encodeURIComponent(accountingPurchaseId)}`,
        ),
      );
    },

    async getPurchaseEntries(accountingPurchaseId) {
      return asArray(
        await requestJson(
          `/accounting/purchases/${encodeURIComponent(accountingPurchaseId)}/entries`,
        ),
      );
    },

    async getSalesAccounting() {
      return asArray(await requestJson("/accounting/sales"));
    },

    async getSalesAccountingById(accountingSalesId) {
      return asObject(
        await requestJson(
          `/accounting/sales/${encodeURIComponent(accountingSalesId)}`,
        ),
      );
    },

    async getSalesEntries(accountingSalesId) {
      return asArray(
        await requestJson(
          `/accounting/sales/${encodeURIComponent(accountingSalesId)}/entries`,
        ),
      );
    },
  });
})(window);
