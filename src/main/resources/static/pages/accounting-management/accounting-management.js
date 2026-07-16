"use strict";

/**
 * 銷售帳務管理（唯讀 API 版本）
 * 資料來源：GET /api/accounting/sales
 */

const ACCOUNTING_TYPES = {
  VEHICLE_SALE: "已成交銷售",
  DEPOSIT_REVENUE: "其他入帳",
};

const ACCOUNTING_STATUS_LABELS = {
  PENDING_REVIEW: "待覆核",
  CONFIRMED: "已確認",
  VOIDED: "已作廢",
};

const accountingState = { records: [], filteredRecords: [] };

document.addEventListener("DOMContentLoaded", initAccountingManagement);

async function initAccountingManagement() {
  bindEvents();
  disableUnavailableWriteActions();
  await loadData();
}

function bindEvents() {
  getElement("accountingSearchButton")?.addEventListener("click", applyFilters);
  getElement("accountingMonthFilter")?.addEventListener("change", applyFilters);
  getElement("accountingTypeFilter")?.addEventListener("change", applyFilters);
  getElement("accountingHandlerFilter")?.addEventListener("change", applyFilters);
  getElement("accountingExportButton")?.addEventListener("click", exportCsv);

  const search = getElement("accountingSearchInput");
  search?.addEventListener("keydown", (event) => {
    if (event.key === "Enter") applyFilters();
  });
  search?.addEventListener("input", applyFilters);

  document.addEventListener("click", (event) => {
    const viewButton = event.target.closest("[data-view-accounting-id]");
    if (viewButton) {
      openRecordModal(viewButton.dataset.viewAccountingId ?? "");
      return;
    }

    const closeButton = event.target.closest("[data-close-accounting-modal]");
    if (closeButton) {
      closeModal(closeButton.dataset.closeAccountingModal);
      return;
    }

    const modal = event.target.closest("#accountingRecordModal, #cancelledDepositModal");
    if (modal && event.target === modal) closeModal(modal.id);
  });
}

function disableUnavailableWriteActions() {
  const button = getElement("openCancelledDepositModalButton");
  if (button) {
    button.hidden = true;
    button.disabled = true;
    button.title = "其他入帳寫入 API 尚未完成";
  }
}

async function loadData() {
  renderLoadingState();

  try {
    if (!window.AccountingApiService) {
      throw new Error("找不到 AccountingApiService，請確認 HTML 載入順序");
    }

    const payload = await window.AccountingApiService.getSalesAccounting();
    accountingState.records = payload
      .map(mapSalesAccountingApiRecord)
      .filter((record) => record.salesAccountingId && record.orderId)
      .sort(compareDateDesc);

    populateMonthFilter();
    populateHandlerFilter();
    applyFilters();
  } catch (error) {
    console.error("銷售帳務 API 載入失敗：", error);
    renderLoadError(error);
  }
}

function mapSalesAccountingApiRecord(source) {
  const record = source ?? {};
  const vehicle = record.vehicle ?? record.vehicleSnapshot ?? {};
  const sourceType = String(pick(record, ["sourceType"], "VEHICLE_SALE") || "VEHICLE_SALE").toUpperCase();
  const isDeposit = sourceType === "CANCELLED_ORDER_DEPOSIT";

  return {
    salesAccountingId: pick(record, ["accountingSalesId", "salesAccountingId", "accountingId"]),
    orderId: pick(record, ["orderId"]),
    sourceType,
    accountingType: isDeposit ? "DEPOSIT_REVENUE" : "VEHICLE_SALE",
    accountingStatus: String(pick(record, ["accountingStatus", "statusCode", "status"], "") || "").toUpperCase(),
    transactionDate: pick(record, ["transactionDate", "entryDate"]),
    customerId: pick(record, ["customerId"]),
    customerName: pick(record, ["customerName"]),
    vehicleId: pick(record, ["vehicleId"], pick(vehicle, ["vehicleId", "id"])),
    vehicleSnapshot: {
      plateNumber: pick(record, ["plate", "licensePlate", "plateNumber"], pick(vehicle, ["plate", "licensePlate", "plateNumber"])),
      brand: pick(record, ["brand", "vehicleBrand"], pick(vehicle, ["brand"])),
      model: pick(record, ["model", "modelName", "vehicleModel"], pick(vehicle, ["model", "modelName", "name"])),
      year: pick(record, ["year", "manufactureYear"], pick(vehicle, ["year", "manufactureYear"])),
      color: pick(record, ["color"], pick(vehicle, ["color"])),
    },
    salespersonId: pick(record, ["salespersonId"]),
    salespersonName: pick(record, ["salespersonName"]),
    handledByEmployeeId: pick(record, ["handledByEmployeeId"]),
    handledByEmployeeName: pick(record, ["handledByEmployeeName"]),
    reviewedByEmployeeId: pick(record, ["reviewedByEmployeeId"]),
    reviewedByEmployeeName: pick(record, ["reviewedByEmployeeName"]),
    recognizedAmount: toAmount(pick(record, ["recognizedRevenue", "recognizedAmount", "saleAmount"])),
    saleAmount: toAmount(pick(record, ["recognizedRevenue", "saleAmount", "recognizedAmount"])),
    totalCashReceipts: toAmount(pick(record, ["totalCashReceipts"])),
    totalCashRefunds: toAmount(pick(record, ["totalCashRefunds"])),
    netCashReceived: toAmount(pick(record, ["netCashReceived"])),
    acquisitionCost: toAmount(pick(record, ["acquisitionCost"])),
    preparationCost: toAmount(pick(record, ["preparationCost"])),
    commissionAmount: toAmount(pick(record, ["commissionAmount"])),
    grossProfit: toAmount(pick(record, ["grossProfit"])),
    grossMarginRate: toAmount(pick(record, ["grossMarginRate"])),
    contributionProfit: toAmount(pick(record, ["contributionProfit"])),
    paymentStatus: pick(record, ["paymentStatus"]),
    orderStatus: pick(record, ["orderStatus"], isDeposit ? "CANCELLED" : "COMPLETED"),
    paymentMethodCode: pick(record, ["paymentMethodCode"]),
    depositAmount: toAmount(pick(record, ["depositAmount", "originalDepositAmount"])),
    originalDepositAmount: toAmount(pick(record, ["originalDepositAmount", "depositAmount"])),
    refundedAmount: toAmount(pick(record, ["refundedAmount", "totalCashRefunds"])),
    cancellationReason: pick(record, ["cancellationReason"]),
    notes: pick(record, ["note", "notes"]),
  };
}

function pick(object, keys, fallback = "") {
  for (const key of keys) {
    if (object && object[key] !== undefined && object[key] !== null) return object[key];
  }
  return fallback;
}

function compareDateDesc(left, right) {
  return String(right.transactionDate ?? "").localeCompare(String(left.transactionDate ?? ""));
}

function populateMonthFilter() {
  const select = getElement("accountingMonthFilter");
  if (!select) return;

  const months = [...new Set(accountingState.records.map((record) => getMonthKey(record.transactionDate)).filter(Boolean))]
    .sort((a, b) => b.localeCompare(a));

  select.innerHTML = [
    '<option value="">全部月份</option>',
    ...months.map((month) => `<option value="${escapeHtml(month)}">${escapeHtml(formatMonthLabel(month))}</option>`),
  ].join("");
  select.value = months[0] ?? "";
}

function populateHandlerFilter() {
  const select = getElement("accountingHandlerFilter");
  if (!select) return;

  const handlers = new Map();
  for (const record of accountingState.records) {
    if (record.handledByEmployeeId) handlers.set(record.handledByEmployeeId, record.handledByEmployeeName || record.handledByEmployeeId);
  }

  select.innerHTML = [
    '<option value="">全部經手人員</option>',
    ...[...handlers.entries()].sort((a, b) => a[1].localeCompare(b[1], "zh-Hant")).map(
      ([id, name]) => `<option value="${escapeHtml(id)}">${escapeHtml(`${name}｜${id}`)}</option>`,
    ),
  ].join("");
}

function applyFilters() {
  const keyword = (getElement("accountingSearchInput")?.value ?? "").trim().toLowerCase();
  const month = getElement("accountingMonthFilter")?.value ?? "";
  const type = getElement("accountingTypeFilter")?.value ?? "";
  const handler = getElement("accountingHandlerFilter")?.value ?? "";

  accountingState.filteredRecords = accountingState.records.filter((record) => {
    const vehicle = record.vehicleSnapshot;
    const searchable = [
      record.salesAccountingId,
      record.orderId,
      record.customerId,
      record.customerName,
      record.vehicleId,
      vehicle.plateNumber,
      vehicle.brand,
      vehicle.model,
      record.salespersonId,
      record.salespersonName,
      record.handledByEmployeeId,
      record.handledByEmployeeName,
      record.paymentStatus,
    ].filter(Boolean).join(" ").toLowerCase();

    return (
      (!keyword || searchable.includes(keyword)) &&
      (!month || getMonthKey(record.transactionDate) === month) &&
      (!type || record.accountingType === type) &&
      (!handler || record.handledByEmployeeId === handler)
    );
  });

  renderTable(accountingState.filteredRecords);
  renderTotals(accountingState.filteredRecords);
  renderOverview(accountingState.filteredRecords, month);
  renderResultInfo(accountingState.filteredRecords);
}

function renderTable(records) {
  const body = getElement("salesAccountingTableBody");
  if (!body) return;

  if (!records.length) {
    body.innerHTML = '<tr><td class="px-6 py-12 text-center text-on-surface-variant" colspan="7">查無符合條件的銷售帳務資料</td></tr>';
    return;
  }

  body.innerHTML = records.map(renderRow).join("");
}

function renderRow(record) {
  const isDeposit = record.accountingType === "DEPOSIT_REVENUE";
  const vehicle = record.vehicleSnapshot;
  const vehicleName = [vehicle.brand, vehicle.model].filter(Boolean).join(" ");
  const handlerDetail = isDeposit
    ? `保留訂金 <strong>${formatMoney(record.recognizedAmount)}</strong>`
    : `業務獎金 <strong>${formatMoney(record.commissionAmount)}</strong>`;

  const content = isDeposit
    ? `<div class="accounting-cost-cell"><div class="accounting-cost-item"><span class="accounting-cost-label">原訂金</span><span class="accounting-cost-value">${formatMoney(record.originalDepositAmount)}</span></div><div class="accounting-cost-item"><span class="accounting-cost-label">已退款</span><span class="accounting-cost-value">${formatMoney(record.refundedAmount)}</span></div></div>`
    : `<div class="accounting-cost-cell"><div class="accounting-cost-item"><span class="accounting-cost-label">收車成本</span><span class="accounting-cost-value">${formatMoney(record.acquisitionCost)}</span></div><div class="accounting-cost-item"><span class="accounting-cost-label">整備成本</span><span class="accounting-cost-value">${formatMoney(record.preparationCost)}</span></div></div>`;

  return `
    <tr class="border-b border-surface-border hover:bg-surface-container-low/30 transition-colors" data-accounting-id="${escapeHtml(record.salesAccountingId)}">
      <td class="py-3 px-4 whitespace-nowrap">
        <div class="accounting-source-order">
          <span class="font-semibold text-on-surface">${escapeHtml(record.salesAccountingId)}</span>
          <a href="../order-management/order-management.html?order=${encodeURIComponent(normalizeOrderId(record.orderId))}">${escapeHtml(record.orderId)}</a>
          <span class="accounting-source-meta">${escapeHtml(ACCOUNTING_TYPES[record.accountingType] || record.sourceType)}</span>
        </div>
      </td>
      <td class="py-3 px-4">
        <div class="accounting-vehicle-cell">
          <div class="accounting-vehicle-thumb" aria-hidden="true"><span class="material-symbols-outlined accounting-vehicle-placeholder">${isDeposit ? "event_busy" : "directions_car"}</span></div>
          <div class="min-w-0">
            <span class="accounting-vehicle-name">${escapeHtml(isDeposit ? `其他入帳｜${record.customerName || "未命名客戶"}` : vehicleName || "未命名車輛")}</span>
            <span class="accounting-vehicle-meta">${escapeHtml([vehicle.year, vehicle.plateNumber, isDeposit ? record.customerName : ""].filter(Boolean).join("｜"))}</span>
          </div>
        </div>
      </td>
      <td class="py-3 px-4">${content}</td>
      <td class="py-3 px-4">
        <div class="accounting-sales-cell">
          <span class="accounting-sales-name">${escapeHtml(record.handledByEmployeeName || "未指派")}</span>
          <span class="accounting-sales-meta">${escapeHtml(record.handledByEmployeeId || "—")}</span>
          <span class="accounting-sales-bonus">${handlerDetail}</span>
        </div>
      </td>
      <td class="py-3 px-4 font-semibold text-gold-accent accounting-money-cell">${formatMoney(record.recognizedAmount)}</td>
      <td class="py-3 px-4 whitespace-nowrap">${escapeHtml(formatDate(record.transactionDate))}</td>
      <td class="py-3 px-4 text-center accounting-table-action"><button class="erp-btn-sm is-secondary inline-flex items-center justify-center" data-view-accounting-id="${escapeHtml(record.salesAccountingId)}" type="button">查看</button></td>
    </tr>`;
}

function renderTotals(records) {
  const totals = records.reduce((result, record) => {
    if (record.accountingStatus === "VOIDED") return result;
    if (record.accountingType === "VEHICLE_SALE") {
      result.acquisition += record.acquisitionCost;
      result.preparation += record.preparationCost;
      result.commission += record.commissionAmount;
    }
    result.revenue += record.recognizedAmount;
    return result;
  }, { acquisition: 0, preparation: 0, commission: 0, revenue: 0 });

  setText("totalAcquisitionCost", formatMoney(totals.acquisition));
  setText("totalPreparationCost", formatMoney(totals.preparation));
  setText("totalCommissionAmount", formatMoney(totals.commission));
  setText("totalSaleAmount", formatMoney(totals.revenue));
}

function renderOverview(records, selectedMonth) {
  const active = records.filter((record) => record.accountingStatus !== "VOIDED");
  const sales = active.filter((record) => record.accountingType === "VEHICLE_SALE");
  const deposits = active.filter((record) => record.accountingType === "DEPOSIT_REVENUE");
  const salesRevenue = sales.reduce((sum, record) => sum + record.recognizedAmount, 0);
  const otherRevenue = deposits.reduce((sum, record) => sum + record.recognizedAmount, 0);
  const grossProfit = sales.reduce((sum, record) => sum + record.grossProfit, 0);
  const grossMargin = salesRevenue > 0 ? (grossProfit / salesRevenue) * 100 : 0;

  setText("kpi-purchased-count", String(active.length));
  setText("kpi-sold-count", String(deposits.length));
  setText("kpi-purchase-total", formatCompactCurrency(salesRevenue));
  setText("kpi-sales-total", formatCompactCurrency(otherRevenue));
  setText("kpi-gross-profit", formatCompactCurrency(grossProfit));
  setText("kpi-gross-margin", `${grossMargin.toFixed(1)}%`);
  setText("accountingOverviewPeriod", selectedMonth ? formatMonthLabel(selectedMonth) : "全部期間");
  setText("accountingCreatedCountLabel", selectedMonth ? "本月建帳" : "期間建帳");
  setText("accountingSoldCountLabel", selectedMonth ? "其他入帳" : "期間其他入帳");
}

function renderResultInfo(records) {
  const sales = records.filter((record) => record.accountingType === "VEHICLE_SALE").length;
  const other = records.length - sales;
  setText(
    "accountingResultInfo",
    records.length
      ? `顯示 1 - ${records.length} 筆，共 ${records.length} 筆銷售帳務（成交 ${sales} 筆、其他入帳 ${other} 筆）`
      : "目前沒有符合條件的帳務資料",
  );
}

function openRecordModal(accountingId) {
  const record = accountingState.records.find((item) => item.salesAccountingId === accountingId);
  if (!record) return;

  const vehicle = record.vehicleSnapshot;
  const isDeposit = record.accountingType === "DEPOSIT_REVENUE";
  setText("accountingRecordModalSubtitle", `${record.salesAccountingId}｜${record.orderId}｜${ACCOUNTING_TYPES[record.accountingType] || record.sourceType}`);

  const body = getElement("accountingRecordModalBody");
  if (body) {
    body.innerHTML = isDeposit
      ? `<div class="grid grid-cols-1 md:grid-cols-2 gap-5">${detailItem("客戶", record.customerName)}${detailItem("經手人員", `${record.handledByEmployeeName || "—"}｜${record.handledByEmployeeId || "—"}`)}${detailItem("原訂金", formatCurrency(record.originalDepositAmount))}${detailItem("退款金額", formatCurrency(record.refundedAmount))}${detailItem("實際入帳", formatCurrency(record.recognizedAmount), true)}${detailItem("入帳日期", formatDate(record.transactionDate))}</div>`
      : `<div class="grid grid-cols-1 md:grid-cols-2 gap-5">${detailItem("車輛", [vehicle.brand, vehicle.model].filter(Boolean).join(" ") || "—")}${detailItem("車牌", vehicle.plateNumber || "—")}${detailItem("經手人員", `${record.handledByEmployeeName || "—"}｜${record.handledByEmployeeId || "—"}`)}${detailItem("業務人員", `${record.salespersonName || "—"}｜${record.salespersonId || "—"}`)}${detailItem("成交收入", formatCurrency(record.recognizedAmount), true)}${detailItem("車輛毛利", formatCurrency(record.grossProfit), true)}${detailItem("貢獻利益", formatCurrency(record.contributionProfit), true)}${detailItem("付款狀態", record.paymentStatus || "—")}${detailItem("帳務狀態", ACCOUNTING_STATUS_LABELS[record.accountingStatus] || record.accountingStatus || "—")}${detailItem("入帳日期", formatDate(record.transactionDate))}</div>`;
  }

  const orderLink = getElement("accountingRecordOrderLink");
  if (orderLink) orderLink.href = `../order-management/order-management.html?order=${encodeURIComponent(normalizeOrderId(record.orderId))}`;
  openModal("accountingRecordModal");
}

function detailItem(label, value, emphasized = false) {
  return `<div class="rounded-xl border border-surface-border bg-surface-container-low p-4"><p class="font-label-sm text-label-sm text-on-surface-variant">${escapeHtml(label)}</p><p class="mt-2 font-body-md text-body-md ${emphasized ? "font-semibold text-gold-accent" : "text-on-surface"}">${escapeHtml(value || "—")}</p></div>`;
}

function exportCsv() {
  if (!accountingState.filteredRecords.length) {
    window.alert("目前沒有可匯出的帳務資料");
    return;
  }

  const rows = [[
    "銷售帳務編號", "訂單編號", "來源類型", "帳務狀態", "交易日期", "客戶",
    "車輛編號", "車牌", "車輛", "經手人員", "認列收入", "收車成本", "整備成本",
    "業務獎金", "毛利", "貢獻利益", "付款狀態",
  ], ...accountingState.filteredRecords.map((record) => [
    record.salesAccountingId,
    record.orderId,
    record.sourceType,
    record.accountingStatus,
    record.transactionDate,
    record.customerName,
    record.vehicleId,
    record.vehicleSnapshot.plateNumber,
    [record.vehicleSnapshot.brand, record.vehicleSnapshot.model].filter(Boolean).join(" "),
    `${record.handledByEmployeeName || ""}｜${record.handledByEmployeeId || ""}`,
    record.recognizedAmount,
    record.acquisitionCost,
    record.preparationCost,
    record.commissionAmount,
    record.grossProfit,
    record.contributionProfit,
    record.paymentStatus,
  ])];

  downloadCsv("sales-accounting.csv", rows);
}

function downloadCsv(filename, rows) {
  const csv = rows.map((row) => row.map(escapeCsvCell).join(",")).join("\r\n");
  const url = URL.createObjectURL(new Blob(["\uFEFF", csv], { type: "text/csv;charset=utf-8" }));
  const link = document.createElement("a");
  link.href = url;
  link.download = filename;
  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(url);
}

function renderLoadingState() {
  const body = getElement("salesAccountingTableBody");
  if (body) body.innerHTML = '<tr><td class="px-6 py-12 text-center text-on-surface-variant" colspan="7">正在從 API 載入銷售帳務...</td></tr>';
}

function renderLoadError(error) {
  const body = getElement("salesAccountingTableBody");
  if (body) body.innerHTML = '<tr><td class="px-6 py-12 text-center text-error" colspan="7">銷售帳務 API 載入失敗，請確認 Spring Boot 與資料庫連線。</td></tr>';
  setText("accountingResultInfo", `載入失敗：${error.message}`);
}

function openModal(id) {
  const modal = getElement(id);
  if (!modal) return;
  modal.classList.remove("hidden");
  modal.classList.add("flex");
  document.body.classList.add("overflow-hidden");
}
function closeModal(id) {
  const modal = getElement(id);
  if (!modal) return;
  modal.classList.add("hidden");
  modal.classList.remove("flex");
  document.body.classList.remove("overflow-hidden");
}
function normalizeOrderId(value) { return String(value ?? "").replace(/^ORD-/, "ORD"); }
function getMonthKey(value) { const m = String(value ?? "").match(/^(\d{4})-(\d{2})/); return m ? `${m[1]}-${m[2]}` : ""; }
function formatMonthLabel(value) { const m = String(value ?? "").match(/^(\d{4})-(\d{2})$/); return m ? `${m[1]} 年 ${Number(m[2])} 月` : value; }
function formatDate(value) { const m = String(value ?? "").match(/^(\d{4})-(\d{2})-(\d{2})/); return m ? `${m[1]}/${m[2]}/${m[3]}` : String(value ?? "—"); }
function formatMoney(value) { return toAmount(value).toLocaleString("zh-TW"); }
function formatCurrency(value) { return `NT$ ${formatMoney(value)}`; }
function formatCompactCurrency(value) {
  const amount = toAmount(value);
  if (Math.abs(amount) >= 10000) return `NT$ ${(amount / 10000).toLocaleString("zh-TW", { maximumFractionDigits: 1 })} 萬`;
  return formatCurrency(amount);
}
function toAmount(value) { const n = Number(value); return Number.isFinite(n) ? n : 0; }
function escapeCsvCell(value) { return `"${String(value ?? "").replaceAll('"', '""')}"`; }
function setText(id, value) { const el = getElement(id); if (el) el.textContent = value; }
function getElement(id) { return document.getElementById(id); }
function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}
