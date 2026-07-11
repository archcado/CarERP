"use strict";

/**
 * 採購帳務頁
 *
 * 商業規則：
 * 1. 車輛必須先存在於既有 vehicle-data.js。
 * 2. 車況由既有車籍／車輛資料來源維護，本頁只讀取並顯示。
 * 3. 採購帳務不儲存或修改車況與認證狀態。
 * 4. 本頁不建立車籍、不執行採購審核、不改變庫存或車況。
 *
 * 前端 Demo 的新增、編輯與刪除只更新瀏覽器記憶體，
 * 重新整理後會恢復 procurement-accounting.json 原始內容。
 */

const PROCUREMENT_ACCOUNTING_URL =
  "../../assets/data/accounting/procurement-accounting.json";

const procurementAccountingState = {
  records: [],
  filteredRecords: [],
  editingId: "",
  deletingId: "",
  selectedVehicle: null,
};

const CREATED_BY = {
  userId: "F002",
  name: "陳雅雯",
};

const CONDITION_CONFIG = {
  NORMAL: {
    label: "車況正常",
    badgeClass: "is-success",
  },
  PENDING_INSPECTION: {
    label: "待檢查",
    badgeClass: "is-warning",
  },
  PREPARING: {
    label: "整備中",
    badgeClass: "is-neutral",
  },
  UNKNOWN: {
    label: "未設定",
    badgeClass: "is-neutral",
  },
};

document.addEventListener("DOMContentLoaded", initProcurementAccounting);

async function initProcurementAccounting() {
  bindStaticEvents();
  renderLoadingState();

  try {
    const records = await fetchJson(PROCUREMENT_ACCOUNTING_URL);

    if (!Array.isArray(records)) {
      throw new TypeError(
        "procurement-accounting.json 的根節點必須是陣列",
      );
    }

    procurementAccountingState.records = records
      .filter(isValidAccountingRecord)
      .sort(compareProcurementDateDesc);

    populateMonthFilter();
    populateOfficerOptions();
    applyFilters();
  } catch (error) {
    console.error("採購帳務資料載入失敗：", error);
    renderLoadError(error);
  }
}

async function fetchJson(url) {
  const response = await fetch(url, {
    cache: "no-store",
  });

  if (!response.ok) {
    throw new Error(`HTTP ${response.status}`);
  }

  return response.json();
}

function bindStaticEvents() {
  getElement("procurementSearchButton")?.addEventListener(
    "click",
    applyFilters,
  );

  getElement("procurementSearchInput")?.addEventListener(
    "input",
    applyFilters,
  );

  getElement("procurementSearchInput")?.addEventListener(
    "keydown",
    (event) => {
      if (event.key === "Enter") {
        applyFilters();
      }
    },
  );

  getElement("procurementMonthFilter")?.addEventListener(
    "change",
    applyFilters,
  );

  getElement("procurementConditionFilter")?.addEventListener(
    "change",
    applyFilters,
  );

  getElement("procurementExportButton")?.addEventListener(
    "click",
    exportProcurementAccountingCsv,
  );

  getElement("pm-plate-search-btn")?.addEventListener(
    "click",
    searchExistingVehicle,
  );

  getElement("pm-save-btn")?.addEventListener(
    "click",
    saveProcurementAccounting,
  );

  getElement("deleteProcurementConfirmButton")?.addEventListener(
    "click",
    confirmDeleteAccounting,
  );

  getElement("pm-trade-in")?.addEventListener(
    "change",
    syncTradeInFieldState,
  );

  document.addEventListener("click", handleDocumentClick);
}

function handleDocumentClick(event) {
  const openButton = event.target.closest("[data-modal-open]");

  if (openButton) {
    const modalName = openButton.dataset.modalOpen;
    const recordId = openButton.dataset.recordId ?? "";

    if (modalName === "procurementModal") {
      openProcurementModal(recordId);
      return;
    }

    if (modalName === "viewModal") {
      openViewModal(recordId);
      return;
    }

    if (modalName === "deleteModal") {
      openDeleteModal(recordId);
      return;
    }
  }

  const closeButton = event.target.closest("[data-modal-close]");

  if (closeButton) {
    closeModal(closeButton.dataset.modalClose);
    return;
  }

  const overlay = event.target.closest("[data-modal]");

  if (overlay && event.target === overlay) {
    closeModal(overlay.dataset.modal);
  }
}

function populateMonthFilter() {
  const select = getElement("procurementMonthFilter");

  if (!select) {
    return;
  }

  const months = [
    ...new Set(
      procurementAccountingState.records
        .map((record) => getMonthKey(record.procurementDate))
        .filter(Boolean),
    ),
  ].sort((left, right) => right.localeCompare(left));

  select.innerHTML = [
    '<option value="">全部採購月份</option>',
    ...months.map(
      (month) =>
        `<option value="${escapeHtml(month)}">${escapeHtml(
          formatMonthLabel(month),
        )}</option>`,
    ),
  ].join("");
}

function populateOfficerOptions() {
  const select = getElement("pm-procurement-officer");

  if (!select) {
    return;
  }

  const officers = new Map();

  procurementAccountingState.records.forEach((record) => {
    if (
      record.procurementEmployeeId &&
      record.procurementEmployeeName
    ) {
      officers.set(
        record.procurementEmployeeId,
        record.procurementEmployeeName,
      );
    }
  });

  select.innerHTML = [
    '<option value="">請選擇採購經辦人</option>',
    ...[...officers.entries()]
      .sort((left, right) =>
        left[1].localeCompare(right[1], "zh-Hant"),
      )
      .map(
        ([id, name]) =>
          `<option value="${escapeHtml(id)}">${escapeHtml(
            `${name}｜${id}`,
          )}</option>`,
      ),
  ].join("");
}

function isValidAccountingRecord(record) {
  return Boolean(
    record &&
      typeof record === "object" &&
      record.procurementAccountingId &&
      record.vehicleId,
  );
}

function compareProcurementDateDesc(left, right) {
  return String(right.procurementDate ?? "").localeCompare(
    String(left.procurementDate ?? ""),
  );
}

function applyFilters() {
  const keyword =
    getElement("procurementSearchInput")?.value
      .trim()
      .toLowerCase() ?? "";

  const month =
    getElement("procurementMonthFilter")?.value ?? "";

  const condition =
    getElement("procurementConditionFilter")?.value ?? "";

  procurementAccountingState.filteredRecords =
    procurementAccountingState.records.filter((record) => {
      const vehicle = resolveVehicle(record);
      const currentCondition = getVehicleConditionCode(vehicle);

      const searchable = [
        record.procurementAccountingId,
        record.vehicleId,
        vehicle?.id,
        vehicle?.number,
        vehicle?.plateNumber,
        vehicle?.vin,
        vehicle?.brand,
        vehicle?.model,
        vehicle?.name,
        vehicle?.year,
        record.sellerName,
        record.procurementEmployeeName,
        record.procurementEmployeeId,
      ]
        .filter((value) => value !== null && value !== undefined)
        .join(" ")
        .toLowerCase();

      return (
        (!keyword || searchable.includes(keyword)) &&
        (!month ||
          getMonthKey(record.procurementDate) === month) &&
        (!condition || currentCondition === condition)
      );
    });

  renderAccountingTable(
    procurementAccountingState.filteredRecords,
  );

  renderResultInfo(
    procurementAccountingState.filteredRecords.length,
  );
}

function renderAccountingTable(records) {
  const tableBody = getElement("procurementTableBody");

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
          查無符合條件的採購帳務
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
  const vehicle = resolveVehicle(record);
  const conditionCode = getVehicleConditionCode(vehicle);
  const condition = getConditionConfig(conditionCode);

  const vehicleName =
    [vehicle?.brand, vehicle?.model]
      .filter(Boolean)
      .join(" ") ||
    vehicle?.name ||
    "未命名車輛";

  const vehicleMeta = [
    vehicle?.year,
    vehicle?.plateNumber,
    vehicle?.color,
  ]
    .filter(Boolean)
    .join("｜");

  const vehicleDetailId =
    vehicle?.id ?? record.vehicleId;

  return `
    <tr
      class="border-b border-surface-border hover:bg-surface-container-low/30 transition-colors"
      data-row-id="${escapeHtml(record.procurementAccountingId)}"
    >
      <td class="py-3 px-4 whitespace-nowrap font-medium">
        ${escapeHtml(record.procurementAccountingId)}
      </td>

      <td class="py-3 px-4">
        <div class="procurement-vehicle-cell">
          <a
            class="procurement-vehicle-thumb"
            href="../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(
              vehicleDetailId,
            )}"
            aria-label="查看車輛資料"
          >
            <span
              class="material-symbols-outlined flex w-full h-full items-center justify-center text-on-surface-variant"
            >directions_car</span>
          </a>

          <div class="min-w-0">
            <a
              class="procurement-vehicle-name hover:text-gold-accent"
              href="../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(
                vehicleDetailId,
              )}"
            >
              ${escapeHtml(vehicleName)}
            </a>

            <span class="procurement-vehicle-meta">
              ${escapeHtml(vehicleMeta || record.vehicleId)}
            </span>
          </div>
        </div>
      </td>

      <td
        class="py-3 px-4 text-right font-semibold whitespace-nowrap tabular-nums"
      >
        ${formatNumber(record.procurementAmount)}
      </td>

      <td class="py-3 px-4 whitespace-nowrap">
        ${escapeHtml(formatDate(record.procurementDate))}
      </td>

      <td class="py-3 px-4 whitespace-nowrap">
        <div class="procurement-person-cell">
          <span class="procurement-person-name">
            ${escapeHtml(record.procurementEmployeeName ?? "未指派")}
          </span>

          <span class="procurement-person-code">
            ${escapeHtml(record.procurementEmployeeId ?? "—")}
          </span>
        </div>
      </td>

      <td class="py-3 px-4 whitespace-nowrap">
        <span class="erp-badge ${condition.badgeClass}">
          ${escapeHtml(condition.label)}
        </span>
      </td>

      <td class="py-3 px-4">
        <div class="flex items-center gap-2 justify-center">
          <button
            class="erp-btn-sm is-secondary"
            data-modal-open="viewModal"
            data-record-id="${escapeHtml(
              record.procurementAccountingId,
            )}"
            type="button"
          >
            查看
          </button>

          <button
            class="erp-btn-sm is-secondary"
            data-modal-open="procurementModal"
            data-record-id="${escapeHtml(
              record.procurementAccountingId,
            )}"
            type="button"
          >
            編輯
          </button>

          <button
            class="erp-btn-sm is-primary"
            data-modal-open="deleteModal"
            data-record-id="${escapeHtml(
              record.procurementAccountingId,
            )}"
            type="button"
          >
            刪除
          </button>
        </div>
      </td>
    </tr>
  `;
}

function renderResultInfo(count) {
  setText(
    "procurementResultInfo",
    count
      ? `顯示 1 - ${count} 筆，共 ${count} 筆採購帳務`
      : "共 0 筆採購帳務",
  );
}

function openProcurementModal(recordId = "") {
  resetProcurementForm();
  procurementAccountingState.editingId = recordId;

  if (recordId) {
    const record = findRecord(recordId);

    if (!record) {
      showToast(`找不到帳務 ${recordId}`, "error");
      return;
    }

    fillProcurementForm(record);
    setText("procurementModalTitle", "編輯採購帳務");
  } else {
    setText("procurementModalTitle", "新增採購帳務");
  }

  openModal("procurementModal");
}

function resetProcurementForm() {
  getElement("procurementForm")?.reset();
  procurementAccountingState.selectedVehicle = null;

  setValue("pm-edit-record-id", "");
  setValue("pm-vehicle-id", "");
  setValue(
    "pm-created-by",
    `${CREATED_BY.name}｜${CREATED_BY.userId}`,
  );
  setValue("pm-trade-in", "否");

  getElement("pm-vehicle-search-message")?.classList.add(
    "hidden",
  );

  clearVehicleInfo();
  syncTradeInFieldState();
}

function fillProcurementForm(record) {
  const vehicle = resolveVehicle(record);

  procurementAccountingState.selectedVehicle = vehicle;

  setValue(
    "pm-edit-record-id",
    record.procurementAccountingId,
  );

  setValue(
    "pm-vehicle-id",
    vehicle?.id ?? record.vehicleId,
  );

  setValue(
    "pm-plate-input",
    vehicle?.plateNumber || vehicle?.vin || "",
  );

  setValue("pm-purchase-price", record.procurementAmount);
  setValue("pm-purchase-date", record.procurementDate);

  setValue(
    "pm-procurement-officer",
    record.procurementEmployeeId,
  );

  setValue(
    "pm-created-by",
    `${record.createdByName ?? CREATED_BY.name}｜${
      record.createdByUserId ?? CREATED_BY.userId
    }`,
  );

  setValue("pm-owner-name", record.sellerName ?? "");
  setValue("pm-owner-id", record.sellerIdNumber ?? "");
  setValue("pm-trade-in", record.tradeIn ? "是" : "否");

  setValue(
    "pm-trade-in-price",
    record.tradeInAmount || "",
  );

  setValue("pm-notes", record.notes ?? "");

  fillVehicleInfo(vehicle);
  syncTradeInFieldState();
}

function searchExistingVehicle() {
  const keyword =
    getElement("pm-plate-input")?.value
      .trim()
      .toUpperCase() ?? "";

  if (!keyword) {
    showToast("請輸入車牌號碼、VIN 或車輛編號", "error");
    return;
  }

  const vehicle = getVehicleMasterRecords().find((item) => {
    return (
      String(item.id ?? "").toUpperCase() === keyword ||
      String(item.number ?? "").toUpperCase() === keyword ||
      String(item.plateNumber ?? "").toUpperCase() === keyword ||
      String(item.vin ?? "").toUpperCase() === keyword
    );
  });

  if (!vehicle) {
    procurementAccountingState.selectedVehicle = null;
    setValue("pm-vehicle-id", "");
    clearVehicleInfo();

    getElement("pm-vehicle-search-message")?.classList.remove(
      "hidden",
    );

    showToast(
      "查無既有車輛資料，請先在車籍模組完成建檔",
      "error",
    );
    return;
  }

  const vehicleBusinessId =
    vehicle.id ?? vehicle.number;

  const duplicate = procurementAccountingState.records.some(
    (record) =>
      String(record.vehicleId) === String(vehicleBusinessId) &&
      record.procurementAccountingId !==
        procurementAccountingState.editingId,
  );

  if (duplicate) {
    showToast("此車輛已有採購帳務，不可重複建立", "error");
    return;
  }

  procurementAccountingState.selectedVehicle = vehicle;
  setValue("pm-vehicle-id", vehicleBusinessId);
  fillVehicleInfo(vehicle);

  getElement("pm-vehicle-search-message")?.classList.add(
    "hidden",
  );

  showToast("已帶入既有車輛資料與目前車況", "success");
}

function fillVehicleInfo(vehicle) {
  setText("pm-info-brand", vehicle?.brand ?? "—");

  setText(
    "pm-info-model",
    vehicle?.model ?? vehicle?.name ?? "—",
  );

  setText("pm-info-year", vehicle?.year ?? "—");

  setText(
    "pm-info-displacement",
    vehicle?.displacement ?? "—",
  );

  setText("pm-info-color", vehicle?.color ?? "—");

  renderConditionBadge(
    "pm-info-condition",
    getVehicleConditionCode(vehicle),
  );
}

function clearVehicleInfo() {
  [
    "pm-info-brand",
    "pm-info-model",
    "pm-info-year",
    "pm-info-displacement",
    "pm-info-color",
  ].forEach((id) => setText(id, "—"));

  renderConditionBadge("pm-info-condition", "UNKNOWN");
}

function saveProcurementAccounting() {
  const record = collectFormRecord();

  if (!record) {
    return;
  }

  const index = procurementAccountingState.records.findIndex(
    (item) =>
      item.procurementAccountingId ===
      record.procurementAccountingId,
  );

  if (index >= 0) {
    procurementAccountingState.records[index] = record;
  } else {
    procurementAccountingState.records.push(record);
  }

  procurementAccountingState.records.sort(
    compareProcurementDateDesc,
  );

  closeModal("procurementModal");
  populateMonthFilter();
  populateOfficerOptions();
  applyFilters();

  showToast(
    `採購帳務 ${record.procurementAccountingId} 已儲存`,
    "success",
  );
}

function collectFormRecord() {
  const editingRecord = procurementAccountingState.editingId
    ? findRecord(procurementAccountingState.editingId)
    : null;

  const vehicle =
    procurementAccountingState.selectedVehicle ??
    resolveVehicle(editingRecord);

  if (!vehicle || !getValue("pm-vehicle-id")) {
    showToast("請先查詢並帶入既有車輛資料", "error");
    return null;
  }

  const procurementAmount = Number(
    getValue("pm-purchase-price"),
  );

  const procurementDate = getValue("pm-purchase-date");
  const employeeId = getValue("pm-procurement-officer");

  if (
    !Number.isFinite(procurementAmount) ||
    procurementAmount <= 0
  ) {
    showToast("請填寫正確的採購價格", "error");
    return null;
  }

  if (!procurementDate || !employeeId) {
    showToast(
      "請完成採購日期與採購經辦人",
      "error",
    );
    return null;
  }

  const officer = getOfficer(employeeId);
  const tradeIn = getValue("pm-trade-in") === "是";

  return {
    procurementAccountingId:
      editingRecord?.procurementAccountingId ??
      createNextAccountingId(),

    vehicleId:
      vehicle.id ??
      vehicle.number ??
      editingRecord?.vehicleId,

    vehicleSnapshot: createVehicleSnapshot(vehicle),

    procurementAmount,
    procurementDate,

    procurementEmployeeId: employeeId,
    procurementEmployeeName: officer.name,

    sellerName: getValue("pm-owner-name"),
    sellerIdNumber: getValue("pm-owner-id"),

    tradeIn,

    tradeInAmount: tradeIn
      ? Number(getValue("pm-trade-in-price")) || 0
      : 0,

    accountingStatus:
      editingRecord?.accountingStatus ?? "RECORDED",

    createdByUserId:
      editingRecord?.createdByUserId ?? CREATED_BY.userId,

    createdByName:
      editingRecord?.createdByName ?? CREATED_BY.name,

    createdAt:
      editingRecord?.createdAt ?? new Date().toISOString(),

    notes: getValue("pm-notes"),
  };
}

function openViewModal(recordId) {
  const record = findRecord(recordId);

  if (!record) {
    showToast(`找不到帳務 ${recordId}`, "error");
    return;
  }

  const vehicle = resolveVehicle(record);
  const conditionCode = getVehicleConditionCode(vehicle);

  const vehicleName =
    [vehicle?.brand, vehicle?.model]
      .filter(Boolean)
      .join(" ") ||
    vehicle?.name ||
    "未命名車輛";

  setText(
    "viewModalSubtitle",
    `${record.procurementAccountingId}｜${
      vehicle?.plateNumber ?? "—"
    }`,
  );

  setText("view-vehicle-name", vehicleName);

  setText(
    "view-vehicle-meta",
    [
      vehicle?.year,
      vehicle?.plateNumber,
      vehicle?.color,
      getVehicleMileage(vehicle),
    ]
      .filter(Boolean)
      .join("｜"),
  );

  setText(
    "view-vehicle-id",
    `車輛編號 ${vehicle?.id ?? record.vehicleId}`,
  );

  renderConditionBadge(
    "view-vehicle-status",
    conditionCode,
  );

  renderConditionBadge(
    "view-vehicle-condition",
    conditionCode,
  );

  const link = getElement("view-vehicle-link");

  if (link) {
    link.hidden = false;
    link.href =
      "../vehicle-management/vehicle-management-detail.html?id=" +
      encodeURIComponent(vehicle?.id ?? record.vehicleId);
  }

  setText(
    "view-purchase-price",
    formatCurrency(record.procurementAmount),
  );

  setText(
    "view-purchase-date",
    formatDate(record.procurementDate),
  );

  setText("view-trade-in", record.tradeIn ? "是" : "否");

  setText(
    "view-trade-in-price",
    record.tradeIn
      ? formatCurrency(record.tradeInAmount)
      : "不適用",
  );

  setText("view-owner-name", record.sellerName || "—");
  setText("view-owner-id", record.sellerIdNumber || "—");

  setText(
    "view-procurement-officer",
    `${record.procurementEmployeeName ?? "未指派"}｜${
      record.procurementEmployeeId ?? "—"
    }`,
  );

  setText(
    "view-created-by",
    `${record.createdByName ?? CREATED_BY.name}｜${
      record.createdByUserId ?? CREATED_BY.userId
    }`,
  );

  setText("view-notes", record.notes || "無");

  const image = getElement("view-vehicle-image");

  if (image) {
    const imageUrl =
      vehicle?.image ?? vehicle?.imageUrl ?? "";

    if (imageUrl) {
      image.hidden = false;
      image.src = imageUrl;
      image.alt = vehicleName;
    } else {
      image.hidden = true;
      image.removeAttribute("src");
    }
  }

  openModal("viewModal");
}

function openDeleteModal(recordId) {
  const record = findRecord(recordId);

  if (!record) {
    showToast(`找不到帳務 ${recordId}`, "error");
    return;
  }

  procurementAccountingState.deletingId = recordId;

  setText("deleteModalRecordId", recordId);

  setText(
    "deleteModalMessage",
    `帳務 ${recordId} 將從目前前端假資料中移除。`,
  );

  openModal("deleteModal");
}

function confirmDeleteAccounting() {
  const recordId = procurementAccountingState.deletingId;

  procurementAccountingState.records =
    procurementAccountingState.records.filter(
      (record) =>
        record.procurementAccountingId !== recordId,
    );

  closeModal("deleteModal");
  applyFilters();

  showToast(`採購帳務 ${recordId} 已刪除`, "success");
}

function syncTradeInFieldState() {
  const input = getElement("pm-trade-in-price");
  const enabled = getValue("pm-trade-in") === "是";

  if (!input) {
    return;
  }

  input.disabled = !enabled;
  input.classList.toggle("opacity-50", !enabled);

  if (!enabled) {
    input.value = "";
  }
}

/**
 * 讀取專案既有 vehicle-data.js 所提供的全域陣列。
 * 不要求修改車籍頁面，也不建立額外共用資料檔。
 */
function getVehicleMasterRecords() {
  const candidates = [];

  try {
    if (
      typeof vehicles !== "undefined" &&
      Array.isArray(vehicles)
    ) {
      candidates.push(vehicles);
    }
  } catch (error) {
    console.warn("無法讀取全域 vehicles", error);
  }

  if (Array.isArray(window.vehicles)) {
    candidates.push(window.vehicles);
  }

  if (Array.isArray(window.vehicleData)) {
    candidates.push(window.vehicleData);
  }

  if (Array.isArray(window.VehicleData)) {
    candidates.push(window.VehicleData);
  }

  return candidates.find((items) => items.length > 0) ?? [];
}

function resolveVehicle(record) {
  if (!record) {
    return null;
  }

  const snapshot = record.vehicleSnapshot ?? {};
  const master = getVehicleMasterRecords();

  const matched =
    master.find(
      (vehicle) =>
        String(vehicle.id ?? "") ===
        String(record.vehicleId ?? ""),
    ) ??
    master.find(
      (vehicle) =>
        String(vehicle.number ?? "") ===
        String(record.vehicleId ?? ""),
    ) ??
    master.find(
      (vehicle) =>
        normalizeText(vehicle.plateNumber) &&
        normalizeText(vehicle.plateNumber) ===
          normalizeText(snapshot.plateNumber),
    ) ??
    master.find(
      (vehicle) =>
        normalizeText(vehicle.vin) &&
        normalizeText(vehicle.vin) ===
          normalizeText(snapshot.vin),
    );

  if (!matched) {
    return {
      id: record.vehicleId,
      ...snapshot,
    };
  }

  return {
    ...snapshot,
    ...matched,
  };
}

/**
 * 僅讀取車輛主資料中既有的車況欄位。
 * 不會把販售中、已成交等銷售狀態誤當成車況。
 */
function getVehicleConditionCode(vehicle) {
  if (!vehicle) {
    return "UNKNOWN";
  }

  const candidates = [
    vehicle.vehicleCondition,
    vehicle.conditionStatus,
    vehicle.condition,
    vehicle.registryStatus,
    vehicle.status,
  ];

  for (const value of candidates) {
    const normalized = normalizeCondition(value);

    if (normalized !== "UNKNOWN") {
      return normalized;
    }
  }

  return "UNKNOWN";
}

function normalizeCondition(value) {
  const text = String(value ?? "").trim().toUpperCase();

  if (
    [
      "NORMAL",
      "SELLING",
      "車況正常",
      "正常",
    ].includes(text)
  ) {
    return "NORMAL";
  }

  if (
    [
      "PENDING_INSPECTION",
      "PENDING_CHECK",
      "SOLD",
      "待檢查",
      "待檢驗",
    ].includes(text)
  ) {
    return "PENDING_INSPECTION";
  }

  if (
    [
      "PREPARING",
      "PREP",
      "整備中",
    ].includes(text)
  ) {
    return "PREPARING";
  }

  return "UNKNOWN";
}

function getConditionConfig(code) {
  return CONDITION_CONFIG[code] ?? CONDITION_CONFIG.UNKNOWN;
}

function renderConditionBadge(id, conditionCode) {
  const element = getElement(id);

  if (!element) {
    return;
  }

  const config = getConditionConfig(conditionCode);

  element.textContent = config.label;
  element.className = `erp-badge ${config.badgeClass}`;
}

function createVehicleSnapshot(vehicle) {
  return {
    plateNumber: vehicle?.plateNumber ?? "",
    vin: vehicle?.vin ?? "",
    brand: vehicle?.brand ?? "",
    model: vehicle?.model ?? vehicle?.name ?? "",
    year: vehicle?.year ?? "",
    color: vehicle?.color ?? "",
    mileageKm:
      Number(vehicle?.mileageKm ?? vehicle?.mileage) || 0,
  };
}

function getVehicleMileage(vehicle) {
  const mileage = Number(
    vehicle?.mileageKm ?? vehicle?.mileage,
  );

  return Number.isFinite(mileage) && mileage > 0
    ? `${formatNumber(mileage)} km`
    : "";
}

function findRecord(recordId) {
  return procurementAccountingState.records.find(
    (record) =>
      record.procurementAccountingId === recordId,
  );
}

function getOfficer(employeeId) {
  const record = procurementAccountingState.records.find(
    (item) =>
      item.procurementEmployeeId === employeeId,
  );

  return {
    id: employeeId,
    name:
      record?.procurementEmployeeName ?? "未命名經辦人",
  };
}

function createNextAccountingId() {
  const max = procurementAccountingState.records.reduce(
    (current, record) =>
      Math.max(
        current,
        Number(
          String(
            record.procurementAccountingId ?? "",
          ).match(/(\d+)$/)?.[1] ?? 0,
        ),
      ),
    0,
  );

  return `PA-${String(max + 1).padStart(3, "0")}`;
}

function openModal(name) {
  const modal = document.querySelector(
    `[data-modal="${name}"]`,
  );

  if (!modal) {
    return;
  }

  modal.classList.remove("hidden");
  modal.classList.add("flex");
  document.body.classList.add("overflow-hidden");
}

function closeModal(name) {
  const modal = document.querySelector(
    `[data-modal="${name}"]`,
  );

  if (!modal) {
    return;
  }

  modal.classList.add("hidden");
  modal.classList.remove("flex");

  if (!document.querySelector("[data-modal].flex")) {
    document.body.classList.remove("overflow-hidden");
  }
}

function exportProcurementAccountingCsv() {
  const records =
    procurementAccountingState.filteredRecords;

  if (!records.length) {
    showToast("目前沒有可匯出的採購帳務", "error");
    return;
  }

  const rows = [
    [
      "帳務編號",
      "車輛編號",
      "車牌",
      "VIN",
      "廠牌",
      "車型",
      "目前車況",
      "採購價格",
      "採購日期",
      "採購經辦人",
      "原車主",
      "備註",
    ],
    ...records.map((record) => {
      const vehicle = resolveVehicle(record);

      return [
        record.procurementAccountingId,
        vehicle?.id ?? record.vehicleId,
        vehicle?.plateNumber ?? "",
        vehicle?.vin ?? "",
        vehicle?.brand ?? "",
        vehicle?.model ?? vehicle?.name ?? "",
        getConditionConfig(
          getVehicleConditionCode(vehicle),
        ).label,
        record.procurementAmount,
        record.procurementDate,
        `${record.procurementEmployeeName ?? ""}｜${
          record.procurementEmployeeId ?? ""
        }`,
        record.sellerName ?? "",
        record.notes ?? "",
      ];
    }),
  ];

  const csv = rows
    .map((row) => row.map(escapeCsvCell).join(","))
    .join("\r\n");

  const blob = new Blob(["\uFEFF", csv], {
    type: "text/csv;charset=utf-8",
  });

  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");

  link.href = url;
  link.download = "procurement-accounting.csv";

  document.body.appendChild(link);
  link.click();
  link.remove();

  URL.revokeObjectURL(url);
}

function renderLoadingState() {
  const tableBody = getElement("procurementTableBody");

  if (tableBody) {
    tableBody.innerHTML = `
      <tr>
        <td
          class="px-6 py-12 text-center text-on-surface-variant"
          colspan="7"
        >
          正在載入採購帳務資料...
        </td>
      </tr>
    `;
  }
}

function renderLoadError(error) {
  const tableBody = getElement("procurementTableBody");

  const message =
    window.location.protocol === "file:"
      ? "無法讀取 JSON，請使用 VS Code Live Server 開啟頁面。"
      : "採購帳務資料載入失敗，請確認 JSON 路徑與格式。";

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

  setText(
    "procurementResultInfo",
    `載入失敗：${error.message}`,
  );
}

function showToast(message, type = "success") {
  const toast = getElement("erp-action-toast");

  if (!toast) {
    return;
  }

  toast.textContent = message;
  toast.className = `erp-action-toast ${
    type === "error" ? "is-error" : "is-success"
  }`;

  toast.classList.add("is-visible");

  window.clearTimeout(toast._timer);

  toast._timer = window.setTimeout(() => {
    toast.classList.remove("is-visible");
  }, 2800);
}

function normalizeText(value) {
  return String(value ?? "").trim().toUpperCase();
}

function getMonthKey(value) {
  const match = String(value ?? "").match(
    /^(\d{4})-(\d{2})/,
  );

  return match ? `${match[1]}-${match[2]}` : "";
}

function formatMonthLabel(monthKey) {
  const match = String(monthKey).match(
    /^(\d{4})-(\d{2})$/,
  );

  return match
    ? `${match[1]} 年 ${Number(match[2])} 月`
    : monthKey;
}

function formatDate(value) {
  const match = String(value ?? "").match(
    /^(\d{4})-(\d{2})-(\d{2})/,
  );

  return match
    ? `${match[1]}/${match[2]}/${match[3]}`
    : String(value ?? "—");
}

function formatCurrency(value) {
  return `NT$ ${formatNumber(value)}`;
}

function formatNumber(value) {
  const number = Number(value);

  return Number.isFinite(number)
    ? number.toLocaleString("zh-TW")
    : "0";
}

function escapeCsvCell(value) {
  return `"${String(value ?? "").replaceAll('"', '""')}"`;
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
