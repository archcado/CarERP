"use strict";

/**
 * 銷售帳務明細（API 版本）
 * GET /api/accounting/sales/{id}
 * GET /api/accounting/sales/{id}/entries
 */

const PAYMENT_METHOD_LABELS = {
  CASH: "現金付款",
  LOAN: "銀行貸款",
  CREDIT: "信用卡付款",
};

const ACCOUNTING_STATUS_LABELS = {
  PENDING_REVIEW: "待覆核",
  CONFIRMED: "已確認",
  VOIDED: "已作廢",
};

document.addEventListener("DOMContentLoaded", initAccountingDetail);

async function initAccountingDetail() {
  const accountingId = getAccountingIdFromUrl();
  if (!accountingId) {
    renderErrorState("缺少帳務編號，請從銷售帳務列表進入明細。");
    return;
  }

  try {
    if (!window.AccountingApiService) throw new Error("找不到 AccountingApiService");

    const [detailPayload, entryPayload] = await Promise.all([
      window.AccountingApiService.getSalesAccountingById(accountingId),
      window.AccountingApiService.getSalesEntries(accountingId),
    ]);

    if (!detailPayload) {
      renderErrorState(`找不到帳務資料：${accountingId}`);
      return;
    }

    const record = mapSalesDetail(detailPayload);
    const entries = entryPayload.map(mapSalesEntry).sort(compareEntryDate);
    renderAccountingDetail(record, entries);
    showDetailContent();
  } catch (error) {
    console.error("銷售帳務明細 API 載入失敗：", error);
    renderErrorState(`明細 API 載入失敗：${error.message}`);
  }
}

function mapSalesDetail(source) {
  const record = source ?? {};
  const vehicle = record.vehicle ?? record.vehicleSnapshot ?? {};

  return {
    salesAccountingId: pick(record, ["accountingSalesId", "salesAccountingId", "accountingId"]),
    orderId: pick(record, ["orderId"]),
    sourceType: pick(record, ["sourceType"]),
    accountingStatus: String(pick(record, ["accountingStatus", "status"], "") || "").toUpperCase(),
    transactionDate: pick(record, ["transactionDate"]),
    customerName: pick(record, ["customerName"]),
    customerId: pick(record, ["customerId"]),
    vehicleId: pick(record, ["vehicleId"], pick(vehicle, ["vehicleId", "id"])),
    vehicleSnapshot: {
      plateNumber: pick(record, ["plate", "licensePlate", "plateNumber"], pick(vehicle, ["plate", "licensePlate", "plateNumber"])),
      brand: pick(record, ["brand"], pick(vehicle, ["brand"])),
      model: pick(record, ["model", "modelName"], pick(vehicle, ["model", "modelName", "name"])),
      year: pick(record, ["year", "manufactureYear"], pick(vehicle, ["year", "manufactureYear"])),
      color: pick(record, ["color"], pick(vehicle, ["color"])),
      imageUrl: pick(record, ["imageUrl"], pick(vehicle, ["imageUrl", "image"])),
    },
    salespersonId: pick(record, ["salespersonId"]),
    salespersonName: pick(record, ["salespersonName"]),
    handledByEmployeeId: pick(record, ["handledByEmployeeId"]),
    handledByEmployeeName: pick(record, ["handledByEmployeeName"]),
    reviewedByEmployeeId: pick(record, ["reviewedByEmployeeId"]),
    reviewedByEmployeeName: pick(record, ["reviewedByEmployeeName"]),
    orderTotalAmount: toAmount(pick(record, ["orderTotalAmount", "totalAmount"])),
    recognizedRevenue: toAmount(pick(record, ["recognizedRevenue", "recognizedAmount", "saleAmount"])),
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
    orderPaymentMethodCode: normalizePaymentMethodCode(
      pick(record, ["orderPaymentMethodCode"]),
    ),
    depositAmount: toAmount(pick(record, ["depositAmount"])),
    orderStatus: pick(record, ["orderStatus"], "COMPLETED"),
  };
}

function mapSalesEntry(source) {
  const entry = source ?? {};
  return {
    salesEntryId: pick(entry, ["salesEntryId", "entryId"]),
    entryDate: pick(entry, ["entryDate", "createdAt"]),
    entryTypeCode: pick(entry, ["entryTypeCode"]),
    entryTypeName: pick(entry, ["entryTypeName"], pick(entry, ["entryTypeCode"])),
    amount: toAmount(pick(entry, ["amount"])),
    paymentMethodCode: normalizePaymentMethodCode(
      pick(entry, ["paymentMethodCode"]),
    ),
    referenceNo: pick(entry, ["referenceNo"]),
    isVoided: Boolean(pick(entry, ["isVoided"], false)),
    voidReason: pick(entry, ["voidReason"]),
    cashDelta: toAmount(pick(entry, ["cashDelta"])),
    revenueDelta: toAmount(pick(entry, ["revenueDelta"])),
    runningNetCashReceived: toAmount(pick(entry, ["runningNetCashReceived"])),
    runningRecognizedRevenue: toAmount(pick(entry, ["runningRecognizedRevenue"])),
  };
}

function pick(object, keys, fallback = "") {
  for (const key of keys) {
    if (object && object[key] !== undefined && object[key] !== null) return object[key];
  }
  return fallback;
}

function compareEntryDate(left, right) {
  const dateCompare = String(left.entryDate ?? "").localeCompare(String(right.entryDate ?? ""));
  return dateCompare || String(left.salesEntryId ?? "").localeCompare(String(right.salesEntryId ?? ""));
}

function renderAccountingDetail(record, entries) {
  const vehicle = record.vehicleSnapshot;
  const vehicleName = [vehicle.brand, vehicle.model].filter(Boolean).join(" ") || "未命名車輛";
  const grossProfit = record.grossProfit || record.recognizedRevenue - record.acquisitionCost - record.preparationCost;
  const contributionProfit = record.contributionProfit || grossProfit - record.commissionAmount;
  const grossMargin = record.grossMarginRate || (record.recognizedRevenue > 0 ? (grossProfit / record.recognizedRevenue) * 100 : 0);

  document.title = `智富車庫 ERP - ${record.salesAccountingId} 銷售帳務明細`;
  setText("detail-title", `${vehicleName} 銷售損益明細`);
  setText("detail-subtitle", [`車牌 ${vehicle.plateNumber || "—"}`, `帳務 ${record.salesAccountingId}`, `來源訂單 ${record.orderId || "—"}`].join(" · "));

  renderVehicleSummary(record, vehicle, vehicleName);
  renderSourceOrder(record);
  renderAmountStructure(record);
  setText("summary-gross-profit", formatCurrency(grossProfit));
  setText("summary-contribution-profit", formatCurrency(contributionProfit));
  setText("kpi-margin-rate", `${grossMargin.toFixed(1)}%`);
  renderLedger(entries);
}

function renderVehicleSummary(record, vehicle, vehicleName) {
  setText("summary-vehicle-name", vehicleName);
  setText("summary-vehicle-meta", [vehicle.year ? `${vehicle.year} 年` : "", vehicle.plateNumber, vehicle.color].filter(Boolean).join("｜") || "車輛資料未完整");
  setText("summary-vehicle-id", `車輛編號 ${record.vehicleId || "—"}`);
  setText("summary-sale-date", `成交日期 ${formatDate(record.transactionDate)}`);

  const status = getElement("summary-vehicle-status");
  if (status) {
    status.textContent = record.accountingStatus === "VOIDED" ? "帳務已作廢" : "已成交";
    status.className = record.accountingStatus === "VOIDED" ? "erp-badge is-danger" : "erp-badge is-neutral";
  }

  const image = getElement("summary-vehicle-image");
  const imageWrap = getElement("summary-vehicle-image-wrap");
  const vehicleImageUrl = vehicle.imageUrl || (
    record.vehicleId
      ? `/assets/images/vehicles/${encodeURIComponent(record.vehicleId)}/main.jpg`
      : ""
  );
  if (image && imageWrap && vehicleImageUrl) {
    image.hidden = false;
    image.alt = `${vehicleName} 車輛照片`;
    image.onerror = () => {
      image.hidden = true;
      image.removeAttribute("src");
      imageWrap.classList.remove("has-image");
    };
    image.src = vehicleImageUrl;
    imageWrap.classList.add("has-image");
  }

  const link = getElement("vehicle-detail-link");
  if (link) link.href = `../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(record.vehicleId || "")}`;
}

function renderSourceOrder(record) {
  setText("source-order-id", `訂單 ${record.orderId || "—"}`);
  setText("source-order-status", record.accountingStatus === "VOIDED" ? "帳務已作廢" : "已成交");
  setText("source-customer", record.customerName || "—");
  setText(
    "source-payment",
    PAYMENT_METHOD_LABELS[record.orderPaymentMethodCode]
      || record.orderPaymentMethodCode
      || "—",
  );
  setText("source-deposit", formatCurrency(record.depositAmount));

  const status = getElement("source-order-status");
  if (status) status.className = record.accountingStatus === "VOIDED" ? "erp-badge is-danger" : "erp-badge is-neutral";

  const link = getElement("source-order-link");
  if (link) link.href = `../order-management/order-management.html?order=${encodeURIComponent(normalizeOrderId(record.orderId))}`;
}

function renderAmountStructure(record) {
  setText("kpi-purchase", formatCurrency(record.acquisitionCost));
  setText("kpi-prep", formatCurrency(record.preparationCost));
  setText("kpi-commission", formatCurrency(record.commissionAmount));
  setText("kpi-price", formatCurrency(record.orderTotalAmount));
  setText("kpi-salesperson", `${record.salespersonName || "未指派"}｜${record.salespersonId || "—"}`);
}

function renderLedger(entries) {
  const body = getElement("ledger-body");
  if (!body) return;

  if (!entries.length) {
    body.innerHTML = '<tr><td class="py-10 px-4 text-center text-on-surface-variant" colspan="7">此筆帳務尚無流水</td></tr>';
    setText("total-expense", formatCurrency(0));
    setText("total-income", formatCurrency(0));
    setText("total-balance", formatCurrency(0));
    return;
  }

  let totalRevenue = 0;
  let totalCash = 0;
  let endingCash = 0;

  body.innerHTML = entries.map((entry) => {
    totalRevenue += entry.revenueDelta;
    totalCash += entry.cashDelta;
    endingCash = entry.runningNetCashReceived;
    const voidLabel = entry.isVoided ? "（已作廢）" : "";
    const note = [entry.referenceNo ? `參考號：${entry.referenceNo}` : "", entry.voidReason ? `作廢原因：${entry.voidReason}` : ""].filter(Boolean).join("；") || "—";

    return `<tr class="ledger-row border-b border-surface-border hover:bg-surface-container-low/30 transition-colors">
      <td class="py-3 px-4 whitespace-nowrap">${escapeHtml(formatDate(entry.entryDate))}</td>
      <td class="py-3 px-4 font-medium whitespace-nowrap">${escapeHtml(`${entry.entryTypeName || entry.entryTypeCode}${voidLabel}`)}</td>
      <td class="py-3 px-4 text-right font-semibold ledger-income whitespace-nowrap tabular-nums">${entry.revenueDelta ? escapeHtml(formatCurrency(entry.revenueDelta)) : "—"}</td>
      <td class="py-3 px-4 text-right font-semibold ${entry.cashDelta < 0 ? "ledger-expense" : "ledger-income"} whitespace-nowrap tabular-nums">${entry.cashDelta ? escapeHtml(formatSignedCurrency(entry.cashDelta)) : "—"}</td>
      <td class="py-3 px-4 text-right font-semibold whitespace-nowrap tabular-nums">${escapeHtml(formatCurrency(entry.runningNetCashReceived))}</td>
      <td class="py-3 px-4 whitespace-nowrap">${escapeHtml(PAYMENT_METHOD_LABELS[entry.paymentMethodCode] || entry.paymentMethodCode || "—")}</td>
      <td class="py-3 px-4 text-on-surface-variant">${escapeHtml(note)}</td>
    </tr>`;
  }).join("");

  setText("total-expense", formatCurrency(totalRevenue));
  setText("total-income", formatSignedCurrency(totalCash));
  setText("total-balance", formatCurrency(endingCash));
}

function showDetailContent() {
  const state = getElement("detail-load-state");
  if (state) state.hidden = true;
  document.querySelectorAll("[data-detail-content]").forEach((element) => { element.hidden = false; });
}

function renderErrorState(message) {
  const state = getElement("detail-load-state");
  const messageElement = getElement("detail-load-message");
  if (state) { state.hidden = false; state.setAttribute("role", "alert"); }
  if (messageElement) { messageElement.textContent = message; messageElement.classList.add("text-error"); }
  document.querySelectorAll("[data-detail-content]").forEach((element) => { element.hidden = true; });
}

function getAccountingIdFromUrl() {
  const params = new URLSearchParams(window.location.search);
  return params.get("id") || params.get("accountingId") || "";
}
function normalizePaymentMethodCode(value) {
  return String(value ?? "").trim().toUpperCase();
}
function normalizeOrderId(value) { return String(value ?? "").replace(/^ORD-/, "ORD"); }
function formatDate(value) { const m = String(value ?? "").match(/^(\d{4})-(\d{2})-(\d{2})/); return m ? `${m[1]}/${m[2]}/${m[3]}` : String(value ?? "—"); }
function formatCurrency(value) { return `NT$ ${toAmount(value).toLocaleString("zh-TW")}`; }
function formatSignedCurrency(value) { const n = toAmount(value); return `${n > 0 ? "+" : n < 0 ? "-" : ""}NT$ ${Math.abs(n).toLocaleString("zh-TW")}`; }
function toAmount(value) { const n = Number(value); return Number.isFinite(n) ? n : 0; }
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
