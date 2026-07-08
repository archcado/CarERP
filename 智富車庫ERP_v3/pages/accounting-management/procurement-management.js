"use strict";

/**
 * 採購管理頁
 * 資料來源：
 * - ../../assets/data/accounting/procurement-cases.json
 * - ../../assets/data/accounting/accounting-dictionaries.json
 *
 * 本頁為前端 Demo：
 * 新增、編輯與取消只會更新目前瀏覽器記憶體，重新整理後會還原 JSON。
 */

const PROCUREMENT_CASES_URL =
  "../../assets/data/accounting/procurement-cases.json";
const ACCOUNTING_DICTIONARIES_URL =
  "../../assets/data/accounting/accounting-dictionaries.json";

const procurementState = {
  records: [],
  filteredRecords: [],
  dictionaries: {
    procurementStatuses: [],
    certificationStatuses: [],
    acquisitionSources: [],
  },
  editingId: "",
  cancellingId: "",
};

const CREATED_BY = {
  userId: "F002",
  name: "陳雅雯",
};

document.addEventListener("DOMContentLoaded", initProcurementManagement);

async function initProcurementManagement() {
  bindStaticEvents();
  renderLoadingState();

  try {
    const [records, dictionaries] = await Promise.all([
      fetchJson(PROCUREMENT_CASES_URL),
      fetchJson(ACCOUNTING_DICTIONARIES_URL),
    ]);

    if (!Array.isArray(records)) {
      throw new TypeError("procurement-cases.json 的根節點必須是陣列");
    }

    procurementState.records = records
      .filter(isValidProcurementRecord)
      .sort(compareProcurementDateDesc);
    procurementState.dictionaries = dictionaries ?? {};

    populateDictionaryControls();
    populateMonthFilter();
    populateOfficerOptions();
    applyFilters();
  } catch (error) {
    console.error("採購案件資料載入失敗：", error);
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
  getElement("procurementStatusFilter")?.addEventListener(
    "change",
    applyFilters,
  );
  getElement("procurementExportButton")?.addEventListener(
    "click",
    exportProcurementCsv,
  );

  document.addEventListener("click", handleDocumentClick);

  getElement("pm-plate-search-btn")?.addEventListener(
    "click",
    searchExistingSource,
  );
  getElement("pm-create-source-btn")?.addEventListener(
    "click",
    openNewSourceForm,
  );
  getElement("pm-save-btn")?.addEventListener(
    "click",
    saveProcurementCase,
  );
  getElement("cancelProcurementConfirmButton")?.addEventListener(
    "click",
    confirmCancelProcurement,
  );
  getElement("pm-trade-in")?.addEventListener(
    "change",
    syncTradeInFieldState,
  );
}

function handleDocumentClick(event) {
  const openButton = event.target.closest("[data-modal-open]");

  if (openButton) {
    const modalName = openButton.dataset.modalOpen;

    if (modalName === "procurementModal") {
      const recordId = openButton.dataset.recordId ?? "";
      openProcurementModal(recordId);
      return;
    }

    if (modalName === "viewModal") {
      openViewModal(openButton.dataset.recordId);
      return;
    }

    if (modalName === "cancelModal") {
      openCancelModal(openButton.dataset.recordId);
      return;
    }
  }

  const closeButton = event.target.closest("[data-modal-close]");

  if (closeButton) {
    closeModal(closeButton.dataset.modalClose);
  }

  const overlay = event.target.closest("[data-modal]");

  if (overlay && event.target === overlay) {
    closeModal(overlay.dataset.modal);
  }
}

function populateDictionaryControls() {
  populateSelect(
    "procurementStatusFilter",
    procurementState.dictionaries.procurementStatuses,
    "全部採購狀態",
  );
  populateSelect(
    "pm-procurement-status",
    procurementState.dictionaries.procurementStatuses,
    "請選擇採購狀態",
  );
  populateSelect(
    "pm-cert-status",
    procurementState.dictionaries.certificationStatuses,
    "請選擇認證狀態",
  );
  populateSelect(
    "pm-source-origin",
    procurementState.dictionaries.acquisitionSources,
    "請選擇車輛來源",
  );
}

function populateSelect(id, options, firstLabel) {
  const select = getElement(id);

  if (!select) {
    return;
  }

  select.innerHTML = [
    `<option value="">${escapeHtml(firstLabel)}</option>`,
    ...(Array.isArray(options) ? options : []).map(
      (item) =>
        `<option value="${escapeHtml(item.code)}">${escapeHtml(
          item.name,
        )}</option>`,
    ),
  ].join("");
}

function populateMonthFilter() {
  const select = getElement("procurementMonthFilter");

  if (!select) {
    return;
  }

  const months = [
    ...new Set(
      procurementState.records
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

  procurementState.records.forEach((record) => {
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

function isValidProcurementRecord(record) {
  return Boolean(
    record &&
      typeof record === "object" &&
      record.procurementId &&
      record.vehicleSnapshot,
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
  const month = getElement("procurementMonthFilter")?.value ?? "";
  const status =
    getElement("procurementStatusFilter")?.value ?? "";

  procurementState.filteredRecords =
    procurementState.records.filter((record) => {
      const vehicle = record.vehicleSnapshot ?? {};
      const searchable = [
        record.procurementId,
        record.sourceVehicleId,
        record.vehicleId,
        vehicle.plateNumber,
        vehicle.vin,
        vehicle.brand,
        vehicle.model,
        vehicle.year,
        record.sellerName,
        record.procurementEmployeeName,
        record.procurementEmployeeId,
      ]
        .filter((value) => value !== null && value !== undefined)
        .join(" ")
        .toLowerCase();

      const matchesKeyword =
        !keyword || searchable.includes(keyword);
      const matchesMonth =
        !month || getMonthKey(record.procurementDate) === month;
      const matchesStatus =
        !status || record.procurementStatus === status;

      return matchesKeyword && matchesMonth && matchesStatus;
    });

  renderProcurementTable(procurementState.filteredRecords);
  renderResultInfo(procurementState.filteredRecords.length);
}

function renderProcurementTable(records) {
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
          查無符合條件的採購案件
        </td>
      </tr>
    `;
    return;
  }

  tableBody.innerHTML = records
    .map(renderProcurementRow)
    .join("");
}

function renderProcurementRow(record) {
  const vehicle = record.vehicleSnapshot ?? {};
  const status = getDictionaryLabel(
    "procurementStatuses",
    record.procurementStatus,
  );
  const isCancelled = record.procurementStatus === "CANCELLED";
  const canOpenVehicle =
    Boolean(record.vehicleId) &&
    record.procurementStatus === "COMPLETED";

  const vehicleName =
    [vehicle.brand, vehicle.model].filter(Boolean).join(" ") ||
    "未命名車源";

  const vehicleMeta = [
    vehicle.year,
    vehicle.plateNumber || "未領牌",
    vehicle.color,
    !canOpenVehicle ? "未入庫" : "",
  ]
    .filter(Boolean)
    .join("｜");

  const thumbnail = canOpenVehicle
    ? `<a
         class="procurement-vehicle-thumb"
         href="../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(
           record.vehicleId,
         )}"
         aria-label="查看正式車輛資料"
       >
         <span
           class="material-symbols-outlined flex w-full h-full items-center justify-center text-on-surface-variant"
         >directions_car</span>
       </a>`
    : `<div class="procurement-vehicle-thumb" aria-hidden="true">
         <span
           class="material-symbols-outlined flex w-full h-full items-center justify-center text-on-surface-variant"
         >directions_car</span>
       </div>`;

  const vehicleNameElement = canOpenVehicle
    ? `<a
         class="procurement-vehicle-name hover:text-gold-accent"
         href="../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(
           record.vehicleId,
         )}"
       >${escapeHtml(vehicleName)}</a>`
    : `<span class="procurement-vehicle-name">${escapeHtml(
        vehicleName,
      )}</span>`;

  return `
    <tr
      class="border-b border-surface-border hover:bg-surface-container-low/30 transition-colors"
      data-row-id="${escapeHtml(record.procurementId)}"
    >
      <td class="py-3 px-4 whitespace-nowrap font-medium">
        ${escapeHtml(record.procurementId)}
      </td>

      <td class="py-3 px-4">
        <div class="procurement-vehicle-cell">
          ${thumbnail}
          <div class="min-w-0">
            ${vehicleNameElement}
            <span class="procurement-vehicle-meta">
              ${escapeHtml(vehicleMeta)}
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
        <span class="erp-badge ${getStatusClass(
          record.procurementStatus,
        )}">
          ${escapeHtml(status)}
        </span>
      </td>

      <td class="py-3 px-4">
        <div class="flex items-center gap-2 justify-center">
          <button
            class="erp-btn-sm is-secondary inline-flex items-center justify-center"
            data-modal-open="viewModal"
            data-record-id="${escapeHtml(record.procurementId)}"
            type="button"
          >
            查看
          </button>
          <button
            class="erp-btn-sm is-secondary"
            data-modal-open="procurementModal"
            data-record-id="${escapeHtml(record.procurementId)}"
            type="button"
          >
            編輯
          </button>
          <button
            class="erp-btn-sm is-primary${
              isCancelled ? " opacity-50 cursor-not-allowed" : ""
            }"
            ${
              isCancelled
                ? "disabled"
                : `data-modal-open="cancelModal"`
            }
            data-record-id="${escapeHtml(record.procurementId)}"
            type="button"
          >
            ${isCancelled ? "已取消" : "取消案件"}
          </button>
        </div>
      </td>
    </tr>
  `;
}

function renderResultInfo(count) {
  const element = getElement("procurementResultInfo");

  if (!element) {
    return;
  }

  element.textContent = count
    ? `顯示 1 - ${count} 筆，共 ${count} 筆記錄`
    : "共 0 筆記錄";
}

function openProcurementModal(recordId = "") {
  procurementState.editingId = recordId;
  resetProcurementForm();

  if (recordId) {
    const record = findRecord(recordId);

    if (!record) {
      showToast(`找不到案件 ${recordId}`, "error");
      return;
    }

    fillProcurementForm(record);
    setText("procurementModalTitle", "編輯採購案件");
  } else {
    setText("procurementModalTitle", "新增採購案件");
    getElement("pm-procurement-status").value = "DRAFT";
    getElement("pm-created-by").value =
      `${CREATED_BY.name}｜${CREATED_BY.userId}`;
  }

  openModal("procurementModal");
}

function resetProcurementForm() {
  getElement("procurementForm")?.reset();
  setValue("pm-edit-record-id", "");
  setValue("pm-vehicle-id", "");
  setValue("pm-source-mode", "existing");
  setValue("pm-created-by", `${CREATED_BY.name}｜${CREATED_BY.userId}`);
  setValue("pm-procurement-status", "DRAFT");
  setValue("pm-cert-status", "");
  setValue("pm-trade-in", "否");

  getElement("pm-source-not-found")?.classList.add("hidden");
  setSourceMode("existing");
  clearVehicleInfo();
  syncTradeInFieldState();
}

function fillProcurementForm(record) {
  const vehicle = record.vehicleSnapshot ?? {};

  setValue("pm-edit-record-id", record.procurementId);
  setValue("pm-vehicle-id", record.vehicleId ?? record.sourceVehicleId);
  setValue(
    "pm-plate-input",
    vehicle.plateNumber || vehicle.vin || "",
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
  setValue("pm-procurement-status", record.procurementStatus);
  setValue("pm-cert-status", record.certificationStatus);
  setValue("pm-notes", record.notes ?? "");
  setValue("pm-source-origin", record.acquisitionSourceCode ?? "");

  fillVehicleInfo({
    id: record.vehicleId ?? record.sourceVehicleId,
    ...vehicle,
  });
  setSourceMode("existing");
  syncTradeInFieldState();
}

function searchExistingSource() {
  const keyword =
    getElement("pm-plate-input")?.value.trim().toUpperCase() ?? "";

  if (!keyword) {
    showToast("請輸入車牌號碼或 VIN", "error");
    return;
  }

  const record = procurementState.records.find((item) => {
    const vehicle = item.vehicleSnapshot ?? {};

    return (
      String(vehicle.plateNumber ?? "").toUpperCase() === keyword ||
      String(vehicle.vin ?? "").toUpperCase() === keyword
    );
  });

  if (!record) {
    clearVehicleInfo();
    getElement("pm-source-not-found")?.classList.remove("hidden");
    showToast("查無既有車源，可建立新車源資料", "error");
    return;
  }

  const vehicle = record.vehicleSnapshot ?? {};

  getElement("pm-source-not-found")?.classList.add("hidden");
  fillVehicleInfo({
    id: record.vehicleId ?? record.sourceVehicleId,
    ...vehicle,
  });
  setSourceMode("existing");
  showToast("已帶入既有車源資料", "success");
}

function openNewSourceForm() {
  const keyword = getElement("pm-plate-input")?.value.trim() ?? "";

  setSourceMode("new");
  getElement("pm-source-not-found")?.classList.add("hidden");

  if (keyword.includes("-")) {
    setValue("pm-source-plate", keyword.toUpperCase());
  } else {
    setValue("pm-source-vin", keyword.toUpperCase());
  }
}

function setSourceMode(mode) {
  setValue("pm-source-mode", mode);
  getElement("pm-vehicle-info-block")?.classList.toggle(
    "hidden",
    mode === "new",
  );
  getElement("pm-new-source-form")?.classList.toggle(
    "hidden",
    mode !== "new",
  );
}

function fillVehicleInfo(vehicle) {
  setValue("pm-vehicle-id", vehicle.id ?? "");
  setText("pm-info-brand", vehicle.brand ?? "—");
  setText("pm-info-model", vehicle.model ?? "—");
  setText("pm-info-year", vehicle.year ?? "—");
  setText("pm-info-displacement", vehicle.displacement ?? "—");
  setText("pm-info-color", vehicle.color ?? "—");
}

function clearVehicleInfo() {
  setValue("pm-vehicle-id", "");
  [
    "pm-info-brand",
    "pm-info-model",
    "pm-info-year",
    "pm-info-displacement",
    "pm-info-color",
  ].forEach((id) => setText(id, "—"));
}

function saveProcurementCase() {
  const record = collectProcurementForm();

  if (!record) {
    return;
  }

  const existingIndex = procurementState.records.findIndex(
    (item) => item.procurementId === record.procurementId,
  );

  if (existingIndex >= 0) {
    procurementState.records[existingIndex] = record;
  } else {
    procurementState.records.push(record);
  }

  procurementState.records.sort(compareProcurementDateDesc);
  closeModal("procurementModal");
  populateMonthFilter();
  populateOfficerOptions();
  applyFilters();

  const message =
    record.procurementStatus === "COMPLETED"
      ? `案件 ${record.procurementId} 已完成，可進入車輛整備流程`
      : `案件 ${record.procurementId} 已儲存`;

  showToast(message, "success");
}

function collectProcurementForm() {
  const mode = getElement("pm-source-mode")?.value ?? "existing";
  const editingRecord = procurementState.editingId
    ? findRecord(procurementState.editingId)
    : null;

  let vehicleSnapshot;
  let sourceVehicleId =
    editingRecord?.sourceVehicleId ?? createNextSourceId();
  let vehicleId = editingRecord?.vehicleId ?? null;

  if (mode === "new") {
    const plate = getValue("pm-source-plate");
    const vin = getValue("pm-source-vin");
    const brand = getValue("pm-source-brand");
    const model = getValue("pm-source-model");
    const year = Number(getValue("pm-source-year"));
    const color = getValue("pm-source-color");
    const mileageKm = Number(getValue("pm-source-mileage"));

    if ((!plate && !vin) || !brand || !model || !year) {
      showToast(
        "請填寫車牌或 VIN，以及廠牌、車型與年份",
        "error",
      );
      return null;
    }

    vehicleSnapshot = {
      plateNumber: plate,
      vin,
      brand,
      model,
      year,
      color,
      mileageKm: Number.isFinite(mileageKm) ? mileageKm : 0,
    };
  } else {
    const identifier = getValue("pm-plate-input").toUpperCase();

    const sourceRecord =
      procurementState.records.find((item) => {
        const vehicle = item.vehicleSnapshot ?? {};

        return (
          String(vehicle.plateNumber ?? "").toUpperCase() ===
            identifier ||
          String(vehicle.vin ?? "").toUpperCase() === identifier
        );
      }) ?? editingRecord;

    if (!sourceRecord) {
      showToast("請先查詢既有車源，或建立新車源資料", "error");
      return null;
    }

    vehicleSnapshot = {
      ...(sourceRecord.vehicleSnapshot ?? {}),
    };
    sourceVehicleId =
      sourceRecord.sourceVehicleId ?? sourceVehicleId;
    vehicleId = sourceRecord.vehicleId ?? vehicleId;
  }

  const procurementAmount = Number(
    getValue("pm-purchase-price"),
  );
  const procurementDate = getValue("pm-purchase-date");
  const procurementEmployeeId = getValue(
    "pm-procurement-officer",
  );
  const procurementStatus = getValue(
    "pm-procurement-status",
  );

  if (
    !Number.isFinite(procurementAmount) ||
    procurementAmount <= 0
  ) {
    showToast("請填寫正確的採購價格", "error");
    return null;
  }

  if (
    !procurementDate ||
    !procurementEmployeeId ||
    !procurementStatus
  ) {
    showToast("請完成採購日期、經辦人與採購狀態", "error");
    return null;
  }

  const officer = getOfficer(procurementEmployeeId);
  const now = new Date().toISOString();
  const isCompleted = procurementStatus === "COMPLETED";
  const isApproved =
    procurementStatus === "APPROVED" || isCompleted;

  if (isCompleted && !vehicleId) {
    vehicleId = createNextVehicleId();
  }

  if (!isCompleted) {
    vehicleId = editingRecord?.vehicleId ?? null;
  }

  const tradeIn = getValue("pm-trade-in") === "是";

  return {
    procurementId:
      editingRecord?.procurementId ?? createNextProcurementId(),
    sourceVehicleId,
    vehicleId,
    vehicleSnapshot,
    sellerType: getSellerType(getValue("pm-source-origin")),
    sellerName: getValue("pm-owner-name"),
    sellerIdNumber: getValue("pm-owner-id"),
    acquisitionSourceCode:
      getValue("pm-source-origin") || "DIRECT_PURCHASE",
    procurementAmount,
    procurementDate,
    procurementEmployeeId,
    procurementEmployeeName: officer.name,
    certificationStatus:
      getValue("pm-cert-status") || "PENDING",
    procurementStatus,
    inventoryStatus: isCompleted
      ? "PREPARING"
      : "NOT_IN_STOCK",
    tradeIn,
    tradeInAmount: tradeIn
      ? Number(getValue("pm-trade-in-price")) || 0
      : 0,
    approvedBy: isApproved
      ? editingRecord?.approvedBy ?? "U001"
      : null,
    approvedAt: isApproved
      ? editingRecord?.approvedAt ?? now
      : null,
    completedAt: isCompleted
      ? editingRecord?.completedAt ?? now
      : null,
    createdByUserId:
      editingRecord?.createdByUserId ?? CREATED_BY.userId,
    createdByName:
      editingRecord?.createdByName ?? CREATED_BY.name,
    createdAt: editingRecord?.createdAt ?? now,
    notes: getValue("pm-notes"),
  };
}

function openViewModal(recordId) {
  const record = findRecord(recordId);

  if (!record) {
    showToast(`找不到案件 ${recordId}`, "error");
    return;
  }

  const vehicle = record.vehicleSnapshot ?? {};
  const vehicleName =
    [vehicle.brand, vehicle.model].filter(Boolean).join(" ") ||
    "未命名車源";
  const isCompleted =
    record.procurementStatus === "COMPLETED" &&
    Boolean(record.vehicleId);

  setText(
    "viewModalSubtitle",
    `${record.procurementId}｜${
      vehicle.plateNumber || "未領牌"
    }`,
  );
  setText("view-vehicle-name", vehicleName);
  setText(
    "view-vehicle-meta",
    [
      vehicle.year,
      vehicle.plateNumber || "未領牌",
      vehicle.color,
      vehicle.mileageKm
        ? `${formatNumber(vehicle.mileageKm)} km`
        : "",
    ]
      .filter(Boolean)
      .join("｜"),
  );
  setText(
    "view-vehicle-id",
    isCompleted
      ? `正式車輛編號 ${record.vehicleId}`
      : `待收購車源編號 ${record.sourceVehicleId}`,
  );

  const vehicleStatus = getElement("view-vehicle-status");

  if (vehicleStatus) {
    vehicleStatus.textContent = isCompleted ? "已入庫" : "未入庫";
    vehicleStatus.className = `erp-badge ${
      isCompleted ? "is-success" : "is-warning"
    }`;
  }

  const vehicleLink = getElement("view-vehicle-link");

  if (vehicleLink) {
    vehicleLink.hidden = !isCompleted;
    vehicleLink.href = isCompleted
      ? `../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(
          record.vehicleId,
        )}`
      : "#";
  }

  setText(
    "view-purchase-price",
    formatCurrency(record.procurementAmount),
  );
  setText(
    "view-purchase-date",
    formatDate(record.procurementDate),
  );

  const procurementStatus = getElement(
    "view-procurement-status",
  );

  if (procurementStatus) {
    procurementStatus.textContent = getDictionaryLabel(
      "procurementStatuses",
      record.procurementStatus,
    );
    procurementStatus.className = `erp-badge ${getStatusClass(
      record.procurementStatus,
    )}`;
  }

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
    "view-cert-status",
    getDictionaryLabel(
      "certificationStatuses",
      record.certificationStatus,
    ),
  );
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
    image.hidden = true;
    image.removeAttribute("src");
  }

  openModal("viewModal");
}

function openCancelModal(recordId) {
  const record = findRecord(recordId);

  if (!record) {
    showToast(`找不到案件 ${recordId}`, "error");
    return;
  }

  procurementState.cancellingId = recordId;
  setText("cancelModalRecordId", recordId);
  setText(
    "cancelModalMessage",
    `案件 ${recordId} 將改為「已取消」，資料仍會保留以供稽核。`,
  );
  openModal("cancelModal");
}

function confirmCancelProcurement() {
  const record = findRecord(procurementState.cancellingId);

  if (!record) {
    return;
  }

  record.procurementStatus = "CANCELLED";
  record.inventoryStatus = "NOT_IN_STOCK";
  record.completedAt = null;

  closeModal("cancelModal");
  applyFilters();
  showToast(
    `案件 ${record.procurementId} 已取消，歷史資料已保留`,
    "success",
  );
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

function openModal(name) {
  const modal = document.querySelector(
    `[data-modal="${CSS.escape(name)}"]`,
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
    `[data-modal="${CSS.escape(name)}"]`,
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

function findRecord(recordId) {
  return procurementState.records.find(
    (record) => record.procurementId === recordId,
  );
}

function getOfficer(employeeId) {
  const record = procurementState.records.find(
    (item) => item.procurementEmployeeId === employeeId,
  );

  return {
    id: employeeId,
    name: record?.procurementEmployeeName ?? "未命名經辦人",
  };
}

function getDictionaryLabel(group, code) {
  const items = procurementState.dictionaries[group];
  const item = Array.isArray(items)
    ? items.find((entry) => entry.code === code)
    : null;

  return item?.name ?? code ?? "—";
}

function getStatusClass(status) {
  switch (status) {
    case "COMPLETED":
      return "is-success";
    case "PENDING_APPROVAL":
    case "APPROVED":
      return "is-warning";
    case "CANCELLED":
      return "is-danger";
    default:
      return "is-neutral";
  }
}

function getSellerType(sourceCode) {
  switch (sourceCode) {
    case "DEALER_TRANSFER":
      return "DEALER";
    case "AUCTION":
      return "AUCTION";
    default:
      return "INDIVIDUAL";
  }
}

function createNextProcurementId() {
  const max = procurementState.records.reduce(
    (current, record) =>
      Math.max(
        current,
        Number(
          String(record.procurementId ?? "").match(/(\d+)$/)?.[1] ??
            0,
        ),
      ),
    0,
  );

  return `PD-${String(max + 1).padStart(3, "0")}`;
}

function createNextSourceId() {
  const max = procurementState.records.reduce(
    (current, record) =>
      Math.max(
        current,
        Number(
          String(record.sourceVehicleId ?? "").match(/(\d+)$/)?.[1] ??
            0,
        ),
      ),
    0,
  );

  return `SRC-${String(max + 1).padStart(3, "0")}`;
}

function createNextVehicleId() {
  const max = procurementState.records.reduce(
    (current, record) =>
      Math.max(
        current,
        Number(
          String(record.vehicleId ?? "").match(/(\d+)$/)?.[1] ?? 0,
        ),
      ),
    0,
  );

  return `VEH-${String(max + 1).padStart(3, "0")}`;
}

function exportProcurementCsv() {
  const records = procurementState.filteredRecords;

  if (!records.length) {
    showToast("目前沒有可匯出的採購案件", "error");
    return;
  }

  const rows = [
    [
      "採購編號",
      "車牌",
      "VIN",
      "廠牌",
      "車型",
      "年份",
      "採購價格",
      "採購日期",
      "採購經辦人",
      "採購狀態",
      "認證狀態",
      "庫存狀態",
      "原車主",
      "備註",
    ],
    ...records.map((record) => [
      record.procurementId,
      record.vehicleSnapshot?.plateNumber ?? "",
      record.vehicleSnapshot?.vin ?? "",
      record.vehicleSnapshot?.brand ?? "",
      record.vehicleSnapshot?.model ?? "",
      record.vehicleSnapshot?.year ?? "",
      record.procurementAmount,
      record.procurementDate,
      `${record.procurementEmployeeName ?? ""}｜${
        record.procurementEmployeeId ?? ""
      }`,
      getDictionaryLabel(
        "procurementStatuses",
        record.procurementStatus,
      ),
      getDictionaryLabel(
        "certificationStatuses",
        record.certificationStatus,
      ),
      record.inventoryStatus,
      record.sellerName ?? "",
      record.notes ?? "",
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

  link.href = url;
  link.download = "procurement-cases.csv";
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
          正在載入採購案件資料...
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
      : "採購案件資料載入失敗，請確認 JSON 路徑與格式。";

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

function getMonthKey(value) {
  const match = String(value ?? "").match(/^(\d{4})-(\d{2})/);
  return match ? `${match[1]}-${match[2]}` : "";
}

function formatMonthLabel(monthKey) {
  const match = String(monthKey).match(/^(\d{4})-(\d{2})$/);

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
