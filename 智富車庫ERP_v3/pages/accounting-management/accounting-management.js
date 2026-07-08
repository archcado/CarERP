"use strict";

/**
 * 銷售帳務管理頁
 * 資料來源：assets/data/accounting/sales-accounting.json
 *
 * 注意：
 * 1. 請使用 Live Server 或後端伺服器開啟頁面。
 * 2. 直接使用 file:// 開啟時，瀏覽器通常會阻擋 fetch 讀取 JSON。
 */

const SALES_ACCOUNTING_URL =
  "../../assets/data/accounting/sales-accounting.json";

const accountingState = {
  records: [],
  filteredRecords: [],
};

document.addEventListener("DOMContentLoaded", initAccountingManagement);

async function initAccountingManagement() {
  bindAccountingEvents();
  await loadSalesAccountingData();
}

function bindAccountingEvents() {
  const searchInput = getElement("accountingSearchInput");
  const searchButton = getElement("accountingSearchButton");
  const monthFilter = getElement("accountingMonthFilter");
  const salespersonFilter = getElement("accountingSalespersonFilter");
  const exportButton = getElement("accountingExportButton");

  searchButton?.addEventListener("click", applyAccountingFilters);
  monthFilter?.addEventListener("change", applyAccountingFilters);
  salespersonFilter?.addEventListener("change", applyAccountingFilters);
  exportButton?.addEventListener("click", exportAccountingCsv);

  searchInput?.addEventListener("keydown", (event) => {
    if (event.key === "Enter") {
      applyAccountingFilters();
    }
  });

  searchInput?.addEventListener("input", () => {
    if (!searchInput.value.trim()) {
      applyAccountingFilters();
    }
  });
}

async function loadSalesAccountingData() {
  renderLoadingState();

  try {
    const response = await fetch(SALES_ACCOUNTING_URL, {
      cache: "no-store",
    });

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}`);
    }

    const payload = await response.json();

    if (!Array.isArray(payload)) {
      throw new TypeError("sales-accounting.json 的根節點必須是陣列");
    }

    accountingState.records = payload
      .filter(isValidAccountingRecord)
      .sort(compareTransactionDateDesc);

    populateMonthFilter(accountingState.records);
    populateSalespersonFilter(accountingState.records);
    applyAccountingFilters();
  } catch (error) {
    console.error("銷售帳務資料載入失敗：", error);
    renderLoadError(error);
  }
}

function isValidAccountingRecord(record) {
  return Boolean(
    record &&
      typeof record === "object" &&
      record.salesAccountingId &&
      record.orderId &&
      record.vehicleSnapshot,
  );
}

function compareTransactionDateDesc(left, right) {
  return String(right.transactionDate ?? "").localeCompare(
    String(left.transactionDate ?? ""),
  );
}

function populateMonthFilter(records) {
  const select = getElement("accountingMonthFilter");

  if (!select) {
    return;
  }

  const months = [
    ...new Set(
      records
        .map((record) => getMonthKey(record.transactionDate))
        .filter(Boolean),
    ),
  ].sort((left, right) => right.localeCompare(left));

  select.innerHTML = [
    '<option value="">全部月份</option>',
    ...months.map(
      (month) =>
        `<option value="${escapeHtml(month)}">${escapeHtml(
          formatMonthLabel(month),
        )}</option>`,
    ),
  ].join("");

  const currentMonth = getCurrentMonthKey();
  select.value = months.includes(currentMonth)
    ? currentMonth
    : (months[0] ?? "");
}

function populateSalespersonFilter(records) {
  const select = getElement("accountingSalespersonFilter");

  if (!select) {
    return;
  }

  const salespeople = [
    ...new Set(
      records
        .map((record) => String(record.salespersonName ?? "").trim())
        .filter(Boolean),
    ),
  ].sort((left, right) => left.localeCompare(right, "zh-Hant"));

  select.innerHTML = [
    '<option value="">全部成交業務</option>',
    ...salespeople.map(
      (name) =>
        `<option value="${escapeHtml(name)}">${escapeHtml(name)}</option>`,
    ),
  ].join("");
}

function applyAccountingFilters() {
  const keyword = getElement("accountingSearchInput")?.value
    .trim()
    .toLowerCase() ?? "";
  const selectedMonth = getElement("accountingMonthFilter")?.value ?? "";
  const selectedSalesperson =
    getElement("accountingSalespersonFilter")?.value ?? "";

  accountingState.filteredRecords = accountingState.records.filter((record) => {
    const searchableText = [
      record.salesAccountingId,
      record.orderId,
      record.customerName,
      record.salespersonId,
      record.salespersonName,
      record.vehicleSnapshot?.plateNumber,
      record.vehicleSnapshot?.brand,
      record.vehicleSnapshot?.model,
      record.vehicleSnapshot?.year,
    ]
      .filter((value) => value !== null && value !== undefined)
      .join(" ")
      .toLowerCase();

    const matchesKeyword =
      !keyword || searchableText.includes(keyword);
    const matchesMonth =
      !selectedMonth ||
      getMonthKey(record.transactionDate) === selectedMonth;
    const matchesSalesperson =
      !selectedSalesperson ||
      record.salespersonName === selectedSalesperson;

    return matchesKeyword && matchesMonth && matchesSalesperson;
  });

  renderAccountingTable(accountingState.filteredRecords);
  renderAccountingTotals(accountingState.filteredRecords);
  renderAccountingOverview(
    accountingState.filteredRecords,
    selectedMonth,
  );
  renderResultInfo(accountingState.filteredRecords.length);
}

function renderAccountingTable(records) {
  const tableBody = getElement("salesAccountingTableBody");

  if (!tableBody) {
    return;
  }

  if (!records.length) {
    tableBody.innerHTML = `
      <tr>
        <td
          class="px-6 py-12 text-center text-on-surface-variant"
          colspan="7"
        >
          查無符合條件的銷售損益資料
        </td>
      </tr>
    `;
    return;
  }

  tableBody.innerHTML = records.map(renderAccountingRow).join("");
}

function renderAccountingRow(record) {
  const vehicle = record.vehicleSnapshot ?? {};
  const vehicleName = [vehicle.brand, vehicle.model]
    .filter(Boolean)
    .join(" ");
  const orderQueryId = normalizeOrderQueryId(record.orderId);
  const vehicleDetailId = record.vehicleId ?? "";
  const sourceMeta = getSourceMeta(record);

  return `
    <tr
      class="border-b border-surface-border hover:bg-surface-container-low/30 transition-colors"
      data-accounting-id="${escapeHtml(record.salesAccountingId)}"
      data-source-order-id="${escapeHtml(record.orderId)}"
    >
      <td class="py-3 px-4 whitespace-nowrap">
        <div class="accounting-source-order">
          <span class="font-semibold text-on-surface">
            ${escapeHtml(record.salesAccountingId)}
          </span>
          <a
            href="../order-management/order-management.html?order=${encodeURIComponent(orderQueryId)}"
          >
            ${escapeHtml(record.orderId)}
          </a>
          <span class="accounting-source-meta">${escapeHtml(sourceMeta)}</span>
        </div>
      </td>

      <td class="py-3 px-4">
        <div class="accounting-vehicle-cell">
          <a
            class="accounting-vehicle-thumb"
            href="../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(vehicleDetailId)}"
            aria-label="查看車輛資料"
          >
            <span
              class="material-symbols-outlined accounting-vehicle-placeholder"
              aria-hidden="true"
            >directions_car</span>
          </a>
          <div class="min-w-0">
            <a
              class="accounting-vehicle-name hover:text-gold-accent"
              href="../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(vehicleDetailId)}"
            >
              ${escapeHtml(vehicleName || "未命名車輛")}
            </a>
            <span class="accounting-vehicle-meta">
              ${escapeHtml(
                [vehicle.year, vehicle.plateNumber]
                  .filter(Boolean)
                  .join("｜"),
              )}
            </span>
          </div>
        </div>
      </td>

      <td class="py-3 px-4">
        <div class="accounting-cost-cell">
          <div class="accounting-cost-item">
            <span class="accounting-cost-label">收車</span>
            <span class="accounting-cost-value">
              ${formatMoney(record.acquisitionCost)}
            </span>
          </div>
          <div class="accounting-cost-item">
            <span class="accounting-cost-label">整備</span>
            <span class="accounting-cost-value">
              ${formatMoney(record.preparationCost)}
            </span>
          </div>
        </div>
      </td>

      <td class="py-3 px-4">
        <div class="accounting-sales-cell">
          <span class="accounting-sales-name">
            ${escapeHtml(record.salespersonName ?? "未指派")}
          </span>
          <span class="accounting-sales-meta">
            ${escapeHtml(record.salespersonId ?? "—")}
          </span>
          <span class="accounting-sales-bonus">
            獎金 <strong>${formatMoney(record.commissionAmount)}</strong>
          </span>
        </div>
      </td>

      <td class="py-3 px-4 font-semibold text-gold-accent accounting-money-cell">
        ${formatMoney(record.saleAmount)}
      </td>

      <td class="py-3 px-4 whitespace-nowrap">
        ${escapeHtml(formatDate(record.transactionDate))}
      </td>

      <td class="py-3 px-4 text-center accounting-table-action">
        <a
          class="erp-btn-sm is-secondary inline-flex items-center justify-center"
          href="accounting-detailed.html?id=${encodeURIComponent(record.salesAccountingId)}"
        >
          查看
        </a>
      </td>
    </tr>
  `;
}

function renderAccountingTotals(records) {
  const totals = records.reduce(
    (result, record) => {
      if (record.accountingStatus === "VOIDED") {
        return result;
      }

      result.acquisitionCost += toAmount(record.acquisitionCost);
      result.preparationCost += toAmount(record.preparationCost);
      result.commissionAmount += toAmount(record.commissionAmount);
      result.saleAmount += toAmount(record.saleAmount);

      return result;
    },
    {
      acquisitionCost: 0,
      preparationCost: 0,
      commissionAmount: 0,
      saleAmount: 0,
    },
  );

  setText("totalAcquisitionCost", formatMoney(totals.acquisitionCost));
  setText("totalPreparationCost", formatMoney(totals.preparationCost));
  setText("totalCommissionAmount", formatMoney(totals.commissionAmount));
  setText("totalSaleAmount", formatMoney(totals.saleAmount));
}

function renderAccountingOverview(records, selectedMonth) {
  const activeRecords = records.filter(
    (record) => record.accountingStatus !== "VOIDED",
  );

  const totals = activeRecords.reduce(
    (result, record) => {
      result.acquisitionCost += toAmount(record.acquisitionCost);
      result.saleAmount += toAmount(record.saleAmount);
      result.grossProfit += getGrossProfit(record);
      return result;
    },
    {
      acquisitionCost: 0,
      saleAmount: 0,
      grossProfit: 0,
    },
  );

  const grossMargin =
    totals.saleAmount > 0
      ? (totals.grossProfit / totals.saleAmount) * 100
      : 0;

  setText("kpi-purchased-count", String(activeRecords.length));
  setText("kpi-sold-count", String(activeRecords.length));
  setText(
    "kpi-purchase-total",
    formatCompactCurrency(totals.acquisitionCost),
  );
  setText("kpi-sales-total", formatCompactCurrency(totals.saleAmount));
  setText(
    "kpi-gross-profit",
    formatCompactCurrency(totals.grossProfit),
  );
  setText("kpi-gross-margin", `${grossMargin.toFixed(1)}%`);

  const periodLabel = selectedMonth
    ? formatMonthLabel(selectedMonth)
    : "全部期間";

  setText("accountingOverviewPeriod", periodLabel);
  setText(
    "accountingCreatedCountLabel",
    selectedMonth ? "本月建帳" : "期間建帳",
  );
  setText(
    "accountingSoldCountLabel",
    selectedMonth ? "本月成交" : "期間成交",
  );
}

function renderResultInfo(recordCount) {
  const info = getElement("accountingResultInfo");

  if (!info) {
    return;
  }

  if (recordCount === 0) {
    info.textContent = "目前沒有符合條件的帳務資料";
    return;
  }

  info.textContent = `顯示 1 - ${recordCount} 筆，共 ${recordCount} 筆由已成交訂單產生的帳務`;
}

function renderLoadingState() {
  const tableBody = getElement("salesAccountingTableBody");

  if (tableBody) {
    tableBody.innerHTML = `
      <tr>
        <td
          class="px-6 py-12 text-center text-on-surface-variant"
          colspan="7"
        >
          正在載入銷售損益資料...
        </td>
      </tr>
    `;
  }
}

function renderLoadError(error) {
  const tableBody = getElement("salesAccountingTableBody");
  const resultInfo = getElement("accountingResultInfo");
  const message =
    window.location.protocol === "file:"
      ? "無法讀取 JSON。請使用 VS Code Live Server 開啟此頁面。"
      : "銷售損益資料載入失敗，請確認 JSON 路徑與檔案格式。";

  if (tableBody) {
    tableBody.innerHTML = `
      <tr>
        <td class="px-6 py-12 text-center text-error" colspan="7">
          <div class="flex flex-col items-center gap-2">
            <span class="material-symbols-outlined">error</span>
            <span>${escapeHtml(message)}</span>
          </div>
        </td>
      </tr>
    `;
  }

  if (resultInfo) {
    resultInfo.textContent = `載入失敗：${error.message}`;
  }

  renderAccountingTotals([]);
  renderAccountingOverview([], "");
}

function exportAccountingCsv() {
  const records = accountingState.filteredRecords;

  if (!records.length) {
    window.alert("目前沒有可匯出的銷售損益資料。");
    return;
  }

  const rows = [
    [
      "帳務編號",
      "來源訂單",
      "車牌號碼",
      "車輛",
      "成交業務",
      "收車成本",
      "整備成本",
      "業務獎金",
      "實際售價",
      "毛利",
      "毛利率",
      "成交日期",
      "帳務狀態",
    ],
    ...records.map((record) => [
      record.salesAccountingId,
      record.orderId,
      record.vehicleSnapshot?.plateNumber ?? "",
      [record.vehicleSnapshot?.brand, record.vehicleSnapshot?.model]
        .filter(Boolean)
        .join(" "),
      record.salespersonName ?? "",
      toAmount(record.acquisitionCost),
      toAmount(record.preparationCost),
      toAmount(record.commissionAmount),
      toAmount(record.saleAmount),
      getGrossProfit(record),
      record.grossMarginRate ?? "",
      record.transactionDate ?? "",
      record.accountingStatus ?? "",
    ]),
  ];

  const csv = rows
    .map((row) => row.map(escapeCsvCell).join(","))
    .join("\r\n");

  const blob = new Blob(["\uFEFF", csv], {
    type: "text/csv;charset=utf-8",
  });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  const month =
    getElement("accountingMonthFilter")?.value || "all-periods";

  link.href = url;
  link.download = `sales-accounting-${month}.csv`;
  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(url);
}

function getSourceMeta(record) {
  if (record.accountingStatus === "VOIDED") {
    return "帳務已作廢";
  }

  if (record.sourceType === "ORDER_AUTO_CREATED") {
    return "已成交訂單自動建帳";
  }

  return "帳務紀錄";
}

function getGrossProfit(record) {
  if (Number.isFinite(Number(record.grossProfit))) {
    return toAmount(record.grossProfit);
  }

  return (
    toAmount(record.saleAmount) -
    toAmount(record.acquisitionCost) -
    toAmount(record.preparationCost)
  );
}

function getMonthKey(dateValue) {
  const value = String(dateValue ?? "");
  const match = value.match(/^(\d{4})-(\d{2})/);
  return match ? `${match[1]}-${match[2]}` : "";
}

function getCurrentMonthKey() {
  const now = new Date();
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(2, "0");
  return `${year}-${month}`;
}

function formatMonthLabel(monthKey) {
  const match = String(monthKey).match(/^(\d{4})-(\d{2})$/);

  if (!match) {
    return monthKey;
  }

  return `${match[1]} 年 ${Number(match[2])} 月`;
}

function formatDate(dateValue) {
  const value = String(dateValue ?? "");
  const match = value.match(/^(\d{4})-(\d{2})-(\d{2})$/);

  if (!match) {
    return value || "—";
  }

  return `${match[1]}/${match[2]}/${match[3]}`;
}

function formatMoney(value) {
  return toAmount(value).toLocaleString("zh-TW");
}

function formatCompactCurrency(value) {
  const amount = toAmount(value);

  if (Math.abs(amount) >= 10000) {
    const valueInTenThousands = amount / 10000;
    const digits = Number.isInteger(valueInTenThousands) ? 0 : 1;
    return `NT$ ${valueInTenThousands.toFixed(digits)} 萬`;
  }

  return `NT$ ${amount.toLocaleString("zh-TW")}`;
}

function toAmount(value) {
  const amount = Number(value);
  return Number.isFinite(amount) ? amount : 0;
}

function normalizeOrderQueryId(orderId) {
  return String(orderId ?? "").replaceAll("-", "");
}

function escapeCsvCell(value) {
  const text = String(value ?? "").replaceAll('"', '""');
  return `"${text}"`;
}

function setText(id, value) {
  const element = getElement(id);

  if (element) {
    element.textContent = value;
  }
}

function getElement(id) {
  return document.getElementById(id);
}

function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}
