"use strict";

/**
 * 訂單帳務管理頁
 *
 * 帳務來源：
 * 1. 已成交訂單：系統自動建立車輛銷售帳務。
 * 2. 其他入帳：財務確認來源與可入帳金額後建立帳務。
 *
 * 全額退款不列為收入。
 * 本頁新增的其他入帳只保留於瀏覽器記憶體，重新整理後會恢復 JSON。
 */

const SALES_ACCOUNTING_URL =
  "../../assets/data/accounting/sales-accounting.json";

const ACCOUNTING_TYPES = {
  VEHICLE_SALE: "已成交銷售",
  DEPOSIT_REVENUE: "其他入帳",
};

/**
 * 來源訂單唯讀快照。
 * 現階段訂單頁仍使用內嵌假資料，因此帳務頁先保留必要欄位的快照，
 * 不載入也不修改 order-management.js。未來串接訂單 API 時，僅需將
 * getEligibleDepositSourceOrders() 改為讀取 API 回傳資料。
 */
const DEPOSIT_SOURCE_ORDERS = [
  {
    orderId: "ORD-001",
    customerName: "王小姐",
    orderStatus: "待處理",
    vehiclePlate: "TST-0001",
    originalDepositAmount: 60000,
  },
  {
    orderId: "ORD-002",
    customerName: "李大媽",
    orderStatus: "已成交",
    vehiclePlate: "ABC-1234",
    originalDepositAmount: 50000,
  },
  {
    orderId: "ORD-003",
    customerName: "孫先生",
    orderStatus: "已成交",
    vehiclePlate: "SUN-5678",
    originalDepositAmount: 65000,
  },
  {
    orderId: "ORD-004",
    customerName: "張先生",
    orderStatus: "已取消",
    vehiclePlate: "AUD-9999",
    originalDepositAmount: 80000,
  },
];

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
  const typeFilter = getElement("accountingTypeFilter");
  const handlerFilter = getElement("accountingHandlerFilter");
  const exportButton = getElement("accountingExportButton");

  searchButton?.addEventListener("click", applyAccountingFilters);
  monthFilter?.addEventListener("change", applyAccountingFilters);
  typeFilter?.addEventListener("change", applyAccountingFilters);
  handlerFilter?.addEventListener("change", applyAccountingFilters);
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

  getElement("openCancelledDepositModalButton")?.addEventListener(
    "click",
    openCancelledDepositModal,
  );

  getElement("cancelledOrderId")?.addEventListener(
    "change",
    fillDepositSourceOrder,
  );

  getElement("cancelledRefundedAmount")?.addEventListener(
    "input",
    updateRecognizedDepositAmount,
  );

  getElement("cancelledDepositForm")?.addEventListener(
    "submit",
    createCancelledDepositAccounting,
  );

  document.addEventListener("click", (event) => {
    const closeButton = event.target.closest(
      "[data-close-accounting-modal]",
    );

    if (closeButton) {
      closeModal(closeButton.dataset.closeAccountingModal);
      return;
    }

    const viewButton = event.target.closest(
      "[data-view-accounting-id]",
    );

    if (viewButton) {
      openAccountingRecordModal(
        viewButton.dataset.viewAccountingId,
      );
      return;
    }

    const modal = event.target.closest(
      "#cancelledDepositModal, #accountingRecordModal",
    );

    if (modal && event.target === modal) {
      closeModal(modal.id);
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
      throw new TypeError(
        "sales-accounting.json 的根節點必須是陣列",
      );
    }

    accountingState.records = payload
      .filter(isValidAccountingRecord)
      .map(normalizeAccountingRecord)
      .sort(compareTransactionDateDesc);

    populateMonthFilter(accountingState.records);
    populateHandlerFilter(accountingState.records);
    populateCancelledHandlerOptions(accountingState.records);
    applyAccountingFilters();
  } catch (error) {
    console.error("訂單帳務資料載入失敗：", error);
    renderLoadError(error);
  }
}

function normalizeAccountingRecord(record) {
  const isDeposit =
    record.accountingType === "DEPOSIT_REVENUE" ||
    record.sourceType === "CANCELLED_ORDER_DEPOSIT";

  return {
    ...record,
    accountingType: isDeposit
      ? "DEPOSIT_REVENUE"
      : "VEHICLE_SALE",
    sourceType: isDeposit
      ? "CANCELLED_ORDER_DEPOSIT"
      : "COMPLETED_ORDER",
    handledByEmployeeId:
      record.handledByEmployeeId ??
      record.salespersonId ??
      "",
    handledByEmployeeName:
      record.handledByEmployeeName ??
      record.salespersonName ??
      "",
    recognizedAmount: isDeposit
      ? getRetainedDepositAmount(record)
      : toAmount(
          record.recognizedAmount ?? record.saleAmount,
        ),
  };
}

function isValidAccountingRecord(record) {
  return Boolean(
    record &&
      typeof record === "object" &&
      record.salesAccountingId &&
      record.orderId,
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

function populateHandlerFilter(records) {
  const select = getElement("accountingHandlerFilter");

  if (!select) {
    return;
  }

  const handlers = getHandlers(records);

  select.innerHTML = [
    '<option value="">全部經手人員</option>',
    ...handlers.map(
      (handler) =>
        `<option value="${escapeHtml(handler.id)}">${escapeHtml(
          `${handler.name}｜${handler.id}`,
        )}</option>`,
    ),
  ].join("");
}

function populateCancelledHandlerOptions(records) {
  const select = getElement("cancelledHandler");

  if (!select) {
    return;
  }

  const handlers = getHandlers(records);

  select.innerHTML = [
    '<option value="">請選擇經手人員</option>',
    ...handlers.map(
      (handler) =>
        `<option value="${escapeHtml(
          handler.id,
        )}" data-name="${escapeHtml(handler.name)}">${escapeHtml(
          `${handler.name}｜${handler.id}`,
        )}</option>`,
    ),
  ].join("");
}

function getHandlers(records) {
  const handlers = new Map();

  records.forEach((record) => {
    const id = String(
      record.handledByEmployeeId ?? "",
    ).trim();
    const name = String(
      record.handledByEmployeeName ?? "",
    ).trim();

    if (id && name) {
      handlers.set(id, name);
    }
  });

  return [...handlers.entries()]
    .map(([id, name]) => ({ id, name }))
    .sort((left, right) =>
      left.name.localeCompare(right.name, "zh-Hant"),
    );
}

function applyAccountingFilters() {
  const keyword =
    getElement("accountingSearchInput")?.value
      .trim()
      .toLowerCase() ?? "";

  const selectedMonth =
    getElement("accountingMonthFilter")?.value ?? "";

  const selectedType =
    getElement("accountingTypeFilter")?.value ?? "";

  const selectedHandler =
    getElement("accountingHandlerFilter")?.value ?? "";

  accountingState.filteredRecords =
    accountingState.records.filter((record) => {
      const vehicle = record.vehicleSnapshot ?? {};

      const searchableText = [
        record.salesAccountingId,
        record.orderId,
        record.customerName,
        record.handledByEmployeeId,
        record.handledByEmployeeName,
        vehicle.plateNumber,
        vehicle.brand,
        vehicle.model,
        vehicle.year,
        ACCOUNTING_TYPES[record.accountingType],
      ]
        .filter(
          (value) =>
            value !== null && value !== undefined,
        )
        .join(" ")
        .toLowerCase();

      return (
        (!keyword || searchableText.includes(keyword)) &&
        (!selectedMonth ||
          getMonthKey(record.transactionDate) ===
            selectedMonth) &&
        (!selectedType ||
          record.accountingType === selectedType) &&
        (!selectedHandler ||
          record.handledByEmployeeId === selectedHandler)
      );
    });

  renderAccountingTable(accountingState.filteredRecords);
  renderAccountingTotals(accountingState.filteredRecords);
  renderAccountingOverview(
    accountingState.filteredRecords,
    selectedMonth,
  );
  renderResultInfo(accountingState.filteredRecords);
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
          查無符合條件的訂單帳務資料
        </td>
      </tr>
    `;
    return;
  }

  tableBody.innerHTML = records
    .map(renderAccountingRow)
    .join("");
}

function renderAccountingRow(record) {
  const isDeposit = isDepositRevenue(record);
  const vehicle = record.vehicleSnapshot ?? {};
  const vehicleName = [vehicle.brand, vehicle.model]
    .filter(Boolean)
    .join(" ");
  const orderQueryId = normalizeOrderQueryId(record.orderId);
  const sourceMeta = getSourceMeta(record);
  const recognizedAmount = getRecognizedAmount(record);

  const contentCell = isDeposit
    ? renderDepositContent(record)
    : renderSaleContent(record);

  const handlerDetail = isDeposit
    ? `保留訂金 <strong>${formatMoney(
        recognizedAmount,
      )}</strong>`
    : `業務獎金 <strong>${formatMoney(
        record.commissionAmount,
      )}</strong>`;

  return `
    <tr
      class="border-b border-surface-border hover:bg-surface-container-low/30 transition-colors"
      data-accounting-id="${escapeHtml(
        record.salesAccountingId,
      )}"
      data-source-order-id="${escapeHtml(record.orderId)}"
    >
      <td class="py-3 px-4 whitespace-nowrap">
        <div class="accounting-source-order">
          <span class="font-semibold text-on-surface">
            ${escapeHtml(record.salesAccountingId)}
          </span>
          <a
            href="../order-management/order-management.html?order=${encodeURIComponent(
              orderQueryId,
            )}"
          >
            ${escapeHtml(record.orderId)}
          </a>
          <span class="accounting-source-meta">
            ${escapeHtml(sourceMeta)}
          </span>
        </div>
      </td>

      <td class="py-3 px-4">
        <div class="accounting-vehicle-cell">
          <div class="accounting-vehicle-thumb" aria-hidden="true">
            <span
              class="material-symbols-outlined accounting-vehicle-placeholder"
            >${isDeposit ? "event_busy" : "directions_car"}</span>
          </div>

          <div class="min-w-0">
            <span class="accounting-vehicle-name">
              ${escapeHtml(
                isDeposit
                  ? `其他入帳｜${record.customerName ?? "未命名客戶"}`
                  : vehicleName || "未命名車輛",
              )}
            </span>

            <span class="accounting-vehicle-meta">
              ${escapeHtml(
                [
                  vehicle.year,
                  vehicle.plateNumber,
                  isDeposit ? record.customerName : "",
                ]
                  .filter(Boolean)
                  .join("｜"),
              )}
            </span>
          </div>
        </div>
      </td>

      <td class="py-3 px-4">
        ${contentCell}
      </td>

      <td class="py-3 px-4">
        <div class="accounting-sales-cell">
          <span class="accounting-sales-name">
            ${escapeHtml(
              record.handledByEmployeeName ?? "未指派",
            )}
          </span>

          <span class="accounting-sales-meta">
            ${escapeHtml(
              record.handledByEmployeeId ?? "—",
            )}
          </span>

          <span class="accounting-sales-bonus">
            ${handlerDetail}
          </span>
        </div>
      </td>

      <td
        class="py-3 px-4 font-semibold text-gold-accent accounting-money-cell"
      >
        ${formatMoney(recognizedAmount)}
      </td>

      <td class="py-3 px-4 whitespace-nowrap">
        ${escapeHtml(formatDate(record.transactionDate))}
      </td>

      <td class="py-3 px-4 text-center accounting-table-action">
        <button
          class="erp-btn-sm is-secondary inline-flex items-center justify-center"
          data-view-accounting-id="${escapeHtml(
            record.salesAccountingId,
          )}"
          type="button"
        >
          查看
        </button>
      </td>
    </tr>
  `;
}

function renderSaleContent(record) {
  return `
    <div class="accounting-cost-cell">
      <div class="accounting-cost-item">
        <span class="accounting-cost-label">收車成本</span>
        <span class="accounting-cost-value">
          ${formatMoney(record.acquisitionCost)}
        </span>
      </div>

      <div class="accounting-cost-item">
        <span class="accounting-cost-label">整備成本</span>
        <span class="accounting-cost-value">
          ${formatMoney(record.preparationCost)}
        </span>
      </div>
    </div>
  `;
}

function renderDepositContent(record) {
  return `
    <div class="accounting-cost-cell">
      <div class="accounting-cost-item">
        <span class="accounting-cost-label">原訂金</span>
        <span class="accounting-cost-value">
          ${formatMoney(record.originalDepositAmount)}
        </span>
      </div>

      <div class="accounting-cost-item">
        <span class="accounting-cost-label">已退款</span>
        <span class="accounting-cost-value">
          ${formatMoney(record.refundedAmount)}
        </span>
      </div>
    </div>
  `;
}

function renderAccountingTotals(records) {
  const totals = records.reduce(
    (result, record) => {
      if (record.accountingStatus === "VOIDED") {
        return result;
      }

      if (isVehicleSale(record)) {
        result.acquisitionCost += toAmount(
          record.acquisitionCost,
        );
        result.preparationCost += toAmount(
          record.preparationCost,
        );
        result.commissionAmount += toAmount(
          record.commissionAmount,
        );
      }

      result.recognizedAmount += getRecognizedAmount(record);
      return result;
    },
    {
      acquisitionCost: 0,
      preparationCost: 0,
      commissionAmount: 0,
      recognizedAmount: 0,
    },
  );

  setText(
    "totalAcquisitionCost",
    formatMoney(totals.acquisitionCost),
  );
  setText(
    "totalPreparationCost",
    formatMoney(totals.preparationCost),
  );
  setText(
    "totalCommissionAmount",
    formatMoney(totals.commissionAmount),
  );
  setText(
    "totalSaleAmount",
    formatMoney(totals.recognizedAmount),
  );
}

function renderAccountingOverview(records, selectedMonth) {
  const activeRecords = records.filter(
    (record) => record.accountingStatus !== "VOIDED",
  );

  const saleRecords = activeRecords.filter(isVehicleSale);
  const depositRecords = activeRecords.filter(isDepositRevenue);

  const salesRevenue = saleRecords.reduce(
    (total, record) =>
      total + getRecognizedAmount(record),
    0,
  );

  const depositRevenue = depositRecords.reduce(
    (total, record) =>
      total + getRecognizedAmount(record),
    0,
  );

  const grossProfit = saleRecords.reduce(
    (total, record) => total + getGrossProfit(record),
    0,
  );

  const grossMargin =
    salesRevenue > 0
      ? (grossProfit / salesRevenue) * 100
      : 0;

  setText(
    "kpi-purchased-count",
    String(activeRecords.length),
  );
  setText(
    "kpi-sold-count",
    String(depositRecords.length),
  );
  setText(
    "kpi-purchase-total",
    formatCompactCurrency(salesRevenue),
  );
  setText(
    "kpi-sales-total",
    formatCompactCurrency(depositRevenue),
  );
  setText(
    "kpi-gross-profit",
    formatCompactCurrency(grossProfit),
  );
  setText(
    "kpi-gross-margin",
    `${grossMargin.toFixed(1)}%`,
  );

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
    selectedMonth
      ? "其他入帳"
      : "期間其他入帳",
  );
}

function renderResultInfo(records) {
  const info = getElement("accountingResultInfo");

  if (!info) {
    return;
  }

  if (!records.length) {
    info.textContent = "目前沒有符合條件的帳務資料";
    return;
  }

  const salesCount = records.filter(isVehicleSale).length;
  const depositCount = records.filter(
    isDepositRevenue,
  ).length;

  info.textContent =
    `顯示 1 - ${records.length} 筆，共 ${records.length} 筆訂單帳務` +
    `（成交 ${salesCount} 筆、其他入帳 ${depositCount} 筆）`;
}

function openCancelledDepositModal() {
  const form = getElement("cancelledDepositForm");
  form?.reset();

  populateDepositSourceOrderOptions();

  const today = new Date();
  const localDate = new Date(
    today.getTime() - today.getTimezoneOffset() * 60000,
  )
    .toISOString()
    .slice(0, 10);

  setValue("cancelledTransactionDate", localDate);
  clearDepositSourceOrderFields();
  openModal("cancelledDepositModal");
}

function getEligibleDepositSourceOrders() {
  return DEPOSIT_SOURCE_ORDERS.filter((order) => {
    const hasDeposit = toAmount(order.originalDepositAmount) > 0;
    const isEligibleStatus = order.orderStatus === "已取消";
    const alreadyRecorded = accountingState.records.some(
      (record) =>
        isDepositRevenue(record) &&
        normalizeOrderId(record.orderId) ===
          normalizeOrderId(order.orderId),
    );

    return hasDeposit && isEligibleStatus && !alreadyRecorded;
  });
}

function populateDepositSourceOrderOptions() {
  const select = getElement("cancelledOrderId");

  if (!select) {
    return;
  }

  const options = getEligibleDepositSourceOrders()
    .map(
      (order) => `
        <option value="${escapeHtml(order.orderId)}">
          ${escapeHtml(order.orderId)}｜${escapeHtml(
            order.customerName,
          )}｜訂金 NT$ ${formatMoney(
            order.originalDepositAmount,
          )}
        </option>
      `,
    )
    .join("");

  select.innerHTML = `
    <option value="">請選擇來源訂單</option>
    ${options}
  `;
}

function fillDepositSourceOrder() {
  const orderId = normalizeOrderId(
    getValue("cancelledOrderId"),
  );
  const order = DEPOSIT_SOURCE_ORDERS.find(
    (item) => normalizeOrderId(item.orderId) === orderId,
  );

  if (!order) {
    clearDepositSourceOrderFields();
    return;
  }

  setValue("cancelledCustomerName", order.customerName);
  setValue(
    "cancelledOriginalDeposit",
    `NT$ ${formatMoney(order.originalDepositAmount)}`,
  );
  setValue("cancelledVehiclePlate", order.vehiclePlate);
  setValue("cancelledRefundedAmount", "0");
  updateRecognizedDepositAmount();
}

function clearDepositSourceOrderFields() {
  setValue("cancelledCustomerName", "");
  setValue("cancelledOriginalDeposit", "");
  setValue("cancelledVehiclePlate", "");
  setValue("cancelledRefundedAmount", "0");
  setValue("cancelledRecognizedAmount", "NT$ 0");
}

function updateRecognizedDepositAmount() {
  const original = toAmount(
    getElement("cancelledOriginalDeposit")?.value,
  );
  const refunded = toAmount(
    getElement("cancelledRefundedAmount")?.value,
  );
  const retained = Math.max(original - refunded, 0);

  setValue(
    "cancelledRecognizedAmount",
    `NT$ ${formatMoney(retained)}`,
  );
}

function createCancelledDepositAccounting(event) {
  event.preventDefault();

  const orderId = normalizeOrderId(
    getValue("cancelledOrderId"),
  );
  const customerName = getValue(
    "cancelledCustomerName",
  );
  const originalDepositAmount = toAmount(
    getValue("cancelledOriginalDeposit"),
  );
  const refundedAmount = toAmount(
    getValue("cancelledRefundedAmount"),
  );
  const recognizedAmount =
    originalDepositAmount - refundedAmount;
  const transactionDate = getValue(
    "cancelledTransactionDate",
  );
  const handlerSelect = getElement("cancelledHandler");
  const handledByEmployeeId = handlerSelect?.value ?? "";
  const handledByEmployeeName =
    handlerSelect?.selectedOptions?.[0]?.dataset.name ?? "";
  const vehiclePlate = getValue("cancelledVehiclePlate");
  const cancellationReason = getValue("cancelledReason");
  const notes = getValue("cancelledNotes");
  const sourceOrder = DEPOSIT_SOURCE_ORDERS.find(
    (order) => normalizeOrderId(order.orderId) === orderId,
  );

  if (
    !orderId ||
    !sourceOrder ||
    !customerName ||
    !transactionDate ||
    !handledByEmployeeId ||
    !cancellationReason
  ) {
    window.alert("請選擇來源訂單並完成所有必填欄位。");
    return;
  }

  if (
    customerName !== sourceOrder.customerName ||
    originalDepositAmount !==
      toAmount(sourceOrder.originalDepositAmount) ||
    vehiclePlate !== sourceOrder.vehiclePlate
  ) {
    window.alert("來源訂單資料不一致，請重新選擇訂單。");
    fillDepositSourceOrder();
    return;
  }

  if (
    originalDepositAmount <= 0 ||
    refundedAmount < 0 ||
    refundedAmount > originalDepositAmount
  ) {
    window.alert("請確認原訂金與退款金額是否正確。");
    return;
  }

  if (recognizedAmount <= 0) {
    window.alert(
      "此訂單為全額退款，不應建立訂金收入帳務。",
    );
    return;
  }

  const duplicate = accountingState.records.some(
    (record) =>
      isDepositRevenue(record) &&
      normalizeOrderId(record.orderId) === orderId,
  );

  if (duplicate) {
    window.alert("此來源訂單已有其他入帳紀錄。");
    return;
  }

  const record = normalizeAccountingRecord({
    salesAccountingId: createNextAccountingId(),
    sourceType: "CANCELLED_ORDER_DEPOSIT",
    accountingType: "DEPOSIT_REVENUE",
    orderId,
    orderStatus: "CANCELLED",
    vehicleId: "",
    vehicleSnapshot: {
      plateNumber: vehiclePlate,
      brand: "",
      model: "",
      year: "",
      color: "",
    },
    customerId: "",
    customerName,
    handledByEmployeeId,
    handledByEmployeeName,
    originalDepositAmount,
    refundedAmount,
    recognizedAmount,
    commissionAmount: 0,
    cancellationReason,
    accountingStatus: "CONFIRMED",
    transactionDate,
    createdAt: new Date().toISOString(),
    createdBy: "FINANCE_MANUAL",
    notes,
  });

  accountingState.records.push(record);
  accountingState.records.sort(compareTransactionDateDesc);

  populateMonthFilter(accountingState.records);
  populateHandlerFilter(accountingState.records);
  populateCancelledHandlerOptions(accountingState.records);
  closeModal("cancelledDepositModal");
  applyAccountingFilters();

  window.alert(
    `已建立其他入帳紀錄 ${record.salesAccountingId}。`,
  );
}

function openAccountingRecordModal(accountingId) {
  const record = accountingState.records.find(
    (item) => item.salesAccountingId === accountingId,
  );

  if (!record) {
    return;
  }

  const isDeposit = isDepositRevenue(record);
  const vehicle = record.vehicleSnapshot ?? {};
  const recognizedAmount = getRecognizedAmount(record);

  setText(
    "accountingRecordModalSubtitle",
    `${record.salesAccountingId}｜${record.orderId}｜${
      ACCOUNTING_TYPES[record.accountingType]
    }`,
  );

  const content = isDeposit
    ? `
      <div class="grid grid-cols-1 md:grid-cols-2 gap-5">
        ${detailItem("客戶", record.customerName)}
        ${detailItem(
          "經手人員",
          `${record.handledByEmployeeName ?? "—"}｜${
            record.handledByEmployeeId ?? "—"
          }`,
        )}
        ${detailItem(
          "原訂金",
          `NT$ ${formatMoney(
            record.originalDepositAmount,
          )}`,
        )}
        ${detailItem(
          "退款金額",
          `NT$ ${formatMoney(record.refundedAmount)}`,
        )}
        ${detailItem(
          "實際入帳",
          `NT$ ${formatMoney(recognizedAmount)}`,
          true,
        )}
        ${detailItem(
          "入帳日期",
          formatDate(record.transactionDate),
        )}
        <div class="md:col-span-2">
          ${detailItem(
            "入帳原因",
            record.cancellationReason ?? "—",
          )}
        </div>
        <div class="md:col-span-2">
          ${detailItem("財務備註", record.notes ?? "無")}
        </div>
      </div>
    `
    : `
      <div class="grid grid-cols-1 md:grid-cols-2 gap-5">
        ${detailItem(
          "車輛",
          [vehicle.brand, vehicle.model]
            .filter(Boolean)
            .join(" ") || "—",
        )}
        ${detailItem(
          "車牌",
          vehicle.plateNumber ?? "—",
        )}
        ${detailItem(
          "經手人員",
          `${record.handledByEmployeeName ?? "—"}｜${
            record.handledByEmployeeId ?? "—"
          }`,
        )}
        ${detailItem(
          "業務獎金",
          `NT$ ${formatMoney(
            record.commissionAmount,
          )}`,
        )}
        ${detailItem(
          "成交收入",
          `NT$ ${formatMoney(recognizedAmount)}`,
          true,
        )}
        ${detailItem(
          "車輛毛利",
          `NT$ ${formatMoney(getGrossProfit(record))}`,
          true,
        )}
        ${detailItem(
          "入帳日期",
          formatDate(record.transactionDate),
        )}
        ${detailItem(
          "帳務狀態",
          record.accountingStatus ?? "—",
        )}
      </div>
    `;

  const modalBody = getElement("accountingRecordModalBody");
  if (modalBody) {
    modalBody.innerHTML = content;
  }

  const orderLink = getElement("accountingRecordOrderLink");
  if (orderLink) {
    orderLink.href =
      "../order-management/order-management.html?order=" +
      encodeURIComponent(
        normalizeOrderQueryId(record.orderId),
      );
  }

  openModal("accountingRecordModal");
}

function detailItem(label, value, emphasized = false) {
  return `
    <div class="rounded-xl border border-surface-border bg-surface-container-low p-4">
      <p class="font-label-sm text-label-sm text-on-surface-variant">
        ${escapeHtml(label)}
      </p>
      <p class="mt-2 font-body-md text-body-md ${
        emphasized
          ? "font-semibold text-gold-accent"
          : "text-on-surface"
      }">
        ${escapeHtml(value ?? "—")}
      </p>
    </div>
  `;
}

function openModal(id) {
  const modal = getElement(id);

  if (!modal) {
    return;
  }

  modal.classList.remove("hidden");
  modal.classList.add("flex");
  document.body.classList.add("overflow-hidden");
}

function closeModal(id) {
  const modal = getElement(id);

  if (!modal) {
    return;
  }

  modal.classList.add("hidden");
  modal.classList.remove("flex");

  if (
    !document.querySelector(
      "#cancelledDepositModal.flex, #accountingRecordModal.flex",
    )
  ) {
    document.body.classList.remove("overflow-hidden");
  }
}

function exportAccountingCsv() {
  const records = accountingState.filteredRecords;

  if (!records.length) {
    window.alert("目前沒有可匯出的訂單帳務資料。");
    return;
  }

  const rows = [
    [
      "帳務編號",
      "帳務類型",
      "來源訂單",
      "訂單狀態",
      "客戶",
      "車牌",
      "經手人員",
      "原訂金",
      "退款金額",
      "收車成本",
      "整備成本",
      "相關費用",
      "入帳金額",
      "車輛毛利",
      "入帳日期",
      "帳務狀態",
    ],
    ...records.map((record) => [
      record.salesAccountingId,
      ACCOUNTING_TYPES[record.accountingType] ??
        record.accountingType,
      record.orderId,
      record.orderStatus,
      record.customerName ?? "",
      record.vehicleSnapshot?.plateNumber ?? "",
      `${record.handledByEmployeeName ?? ""}｜${
        record.handledByEmployeeId ?? ""
      }`,
      isDepositRevenue(record)
        ? toAmount(record.originalDepositAmount)
        : "",
      isDepositRevenue(record)
        ? toAmount(record.refundedAmount)
        : "",
      isVehicleSale(record)
        ? toAmount(record.acquisitionCost)
        : "",
      isVehicleSale(record)
        ? toAmount(record.preparationCost)
        : "",
      toAmount(record.commissionAmount),
      getRecognizedAmount(record),
      isVehicleSale(record)
        ? getGrossProfit(record)
        : "",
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
    getElement("accountingMonthFilter")?.value ||
    "all-periods";

  link.href = url;
  link.download = `order-accounting-${month}.csv`;

  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(url);
}

function isVehicleSale(record) {
  return record.accountingType === "VEHICLE_SALE";
}

function isDepositRevenue(record) {
  return record.accountingType === "DEPOSIT_REVENUE";
}

function getSourceMeta(record) {
  if (record.accountingStatus === "VOIDED") {
    return "帳務已作廢";
  }

  return isDepositRevenue(record)
    ? "其他入帳"
    : "已成交訂單自動建帳";
}

function getRecognizedAmount(record) {
  return isDepositRevenue(record)
    ? getRetainedDepositAmount(record)
    : toAmount(
        record.recognizedAmount ?? record.saleAmount,
      );
}

function getRetainedDepositAmount(record) {
  if (
    Number.isFinite(Number(record.recognizedAmount))
  ) {
    return toAmount(record.recognizedAmount);
  }

  return Math.max(
    toAmount(record.originalDepositAmount) -
      toAmount(record.refundedAmount),
    0,
  );
}

function getGrossProfit(record) {
  if (!isVehicleSale(record)) {
    return 0;
  }

  if (Number.isFinite(Number(record.grossProfit))) {
    return toAmount(record.grossProfit);
  }

  return (
    toAmount(record.saleAmount) -
    toAmount(record.acquisitionCost) -
    toAmount(record.preparationCost)
  );
}

function createNextAccountingId() {
  const maximum = accountingState.records.reduce(
    (current, record) =>
      Math.max(
        current,
        Number(
          String(record.salesAccountingId ?? "").match(
            /(\d+)$/,
          )?.[1] ?? 0,
        ),
      ),
    0,
  );

  return `ACC-${String(maximum + 1).padStart(3, "0")}`;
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
          正在載入訂單帳務資料...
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
      : "訂單帳務資料載入失敗，請確認 JSON 路徑與格式。";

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
    resultInfo.textContent =
      `載入失敗：${error.message}`;
  }

  renderAccountingTotals([]);
  renderAccountingOverview([], "");
}

function normalizeOrderId(value) {
  const text = String(value ?? "")
    .trim()
    .toUpperCase()
    .replace(/\s+/g, "");

  if (!text) {
    return "";
  }

  if (/^ORD-\d+$/.test(text)) {
    return text;
  }

  if (/^ORD\d+$/.test(text)) {
    return text.replace(/^ORD/, "ORD-");
  }

  return text;
}

function getMonthKey(dateValue) {
  const value = String(dateValue ?? "");
  const match = value.match(/^(\d{4})-(\d{2})/);

  return match ? `${match[1]}-${match[2]}` : "";
}

function getCurrentMonthKey() {
  const now = new Date();
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(
    2,
    "0",
  );

  return `${year}-${month}`;
}

function formatMonthLabel(monthKey) {
  const match = String(monthKey).match(
    /^(\d{4})-(\d{2})$/,
  );

  if (!match) {
    return monthKey;
  }

  return `${match[1]} 年 ${Number(match[2])} 月`;
}

function formatDate(dateValue) {
  const value = String(dateValue ?? "");
  const match = value.match(
    /^(\d{4})-(\d{2})-(\d{2})$/,
  );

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
    const digits = Number.isInteger(valueInTenThousands)
      ? 0
      : 1;

    return `NT$ ${valueInTenThousands.toFixed(
      digits,
    )} 萬`;
  }

  return `NT$ ${amount.toLocaleString("zh-TW")}`;
}

function toAmount(value) {
  const amount = Number(
    String(value ?? "").replace(/[^\d.-]/g, ""),
  );

  return Number.isFinite(amount) ? amount : 0;
}

function normalizeOrderQueryId(orderId) {
  return String(orderId ?? "").replaceAll("-", "");
}

function escapeCsvCell(value) {
  const text = String(value ?? "").replaceAll(
    '"',
    '""',
  );

  return `"${text}"`;
}

function setText(id, value) {
  const element = getElement(id);

  if (element) {
    element.textContent = value;
  }
}

function setValue(id, value) {
  const element = getElement(id);

  if (element) {
    element.value = value ?? "";
  }
}

function getValue(id) {
  return getElement(id)?.value.trim() ?? "";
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
