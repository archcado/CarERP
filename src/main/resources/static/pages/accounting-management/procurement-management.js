"use strict";

/**
 * 採購案件管理（唯讀 API 版本）
 *
 * 資料來源：GET /api/procurements
 * 本階段尚未提供 POST／PUT／狀態流程 API，因此不保留前端假 CRUD。
 */

const procurementState = {
  records: [],
  filteredRecords: [],
  currentPage: 1,
  pageSize: 10,
};

const VEHICLE_STATUS_CONFIG = {
  STOCK: { label: "在庫", badgeClass: "is-success" },
  PREPARING: { label: "整備中", badgeClass: "is-warning" },
  SOLD: { label: "已售出", badgeClass: "is-neutral" },
  UNKNOWN: { label: "未設定", badgeClass: "is-neutral" },
};

const PROCUREMENT_STATUS_LABELS = {
  DRAFT: "草稿",
  PENDING_REVIEW: "待審核",
  APPROVED: "已核准",
  COMPLETED: "已完成",
  REJECTED: "已駁回",
};

document.addEventListener("DOMContentLoaded", initProcurementPage);

async function initProcurementPage() {
  bindEvents();
  disableUnavailableWriteActions();
  renderLoadingState();

  try {
    ensureApiService();
    const payload = await window.AccountingApiService.getProcurements();

    procurementState.records = payload
      .map(mapProcurementApiRecord)
      .filter(isValidRecord)
      .sort(compareDateDesc);

    populateMonthFilter();
    applyFilters();
  } catch (error) {
    console.error("採購案件 API 載入失敗：", error);
    renderLoadError(error);
  }
}

function ensureApiService() {
  if (!window.AccountingApiService) {
    throw new Error("找不到 AccountingApiService，請確認 HTML 已先載入 accounting-api-service.js");
  }
}

function bindEvents() {
  getElement("procurementSearchButton")?.addEventListener("click", applyFilters);
  getElement("procurementSearchInput")?.addEventListener("input", applyFilters);
  getElement("procurementSearchInput")?.addEventListener("keydown", (event) => {
    if (event.key === "Enter") applyFilters();
  });
  getElement("procurementMonthFilter")?.addEventListener("change", applyFilters);
  getElement("procurementConditionFilter")?.addEventListener("change", applyFilters);
  getElement("procurementExportButton")?.addEventListener("click", exportCsv);

  document.addEventListener("click", (event) => {
    const pageButton = event.target.closest("[data-page-number], [data-page-action]");
    if (pageButton && !pageButton.disabled) {
      const totalPages = getTotalPages();
      if (pageButton.dataset.pageNumber) {
        procurementState.currentPage = Number(pageButton.dataset.pageNumber);
      } else if (pageButton.dataset.pageAction === "previous") {
        procurementState.currentPage = Math.max(1, procurementState.currentPage - 1);
      } else if (pageButton.dataset.pageAction === "next") {
        procurementState.currentPage = Math.min(totalPages, procurementState.currentPage + 1);
      }
      renderCurrentPage();
      return;
    }

    const viewButton = event.target.closest('[data-modal-open="viewModal"]');
    if (viewButton) {
      openViewModal(viewButton.dataset.recordId ?? "");
      return;
    }

    const unavailableButton = event.target.closest(
      '[data-modal-open="procurementModal"], [data-modal-open="deleteModal"]',
    );
    if (unavailableButton) {
      event.preventDefault();
      showToast("寫入 API 尚未完成，目前僅開放查詢", "error");
      return;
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
  });
}

function disableUnavailableWriteActions() {
  const addButton = getElement("addProcurementButton");
  if (addButton) {
    addButton.hidden = true;
    addButton.disabled = true;
    addButton.title = "採購案件寫入 API 尚未完成";
  }
}

function mapProcurementApiRecord(source) {
  const record = source ?? {};
  const vehicle = record.vehicle ?? record.vehicleSummary ?? {};
  const buyer = record.buyerEmployee ?? record.buyer ?? {};
  const reviewer = record.approvedByEmployee ?? record.reviewer ?? {};

  return {
    procurementId: pick(record, ["procurementId", "id"]),
    vehicleId: pick(record, ["vehicleId"], pick(vehicle, ["vehicleId", "id"])),
    procurementDate: pick(record, ["procurementDate", "transactionDate", "purchaseDate"]),
    purchasePrice: toAmount(pick(record, ["purchasePrice", "procurementAmount", "amount"])),
    buyerEmployeeId: pick(
      record,
      ["buyerEmployeeId", "procurementEmployeeId", "handledByEmployeeId"],
      pick(buyer, ["employeeId", "id"]),
    ),
    buyerEmployeeName: pick(
      record,
      ["buyerEmployeeName", "procurementEmployeeName", "handledByEmployeeName"],
      pick(buyer, ["employeeName", "name"]),
    ),
    approvedByEmployeeId: pick(
      record,
      ["approvedByEmployeeId", "reviewedByEmployeeId"],
      pick(reviewer, ["employeeId", "id"]),
    ),
    approvedByEmployeeName: pick(
      record,
      ["approvedByEmployeeName", "reviewedByEmployeeName"],
      pick(reviewer, ["employeeName", "name"]),
    ),
    sellerName: pick(record, ["sellerName", "ownerName"]),
    sellerIdentificationNumber: pick(record, ["sellerIdentificationNumber", "sellerIdNumber", "ownerId"]),
    sourceType: pick(record, ["sourceType", "procurementSource"]),
    procurementStatus: String(pick(record, ["procurementStatus", "status", "statusCode"], "") || "").toUpperCase(),
    tradeIn: Boolean(pick(record, ["tradeIn", "isTradeIn"], false)),
    tradeInAmount: toAmount(pick(record, ["tradeInAmount", "tradeInAllowance"])),
    note: pick(record, ["note", "notes"]),
    createdAt: pick(record, ["createdAt"]),
    updatedAt: pick(record, ["updatedAt"]),
    vehicle: {
      id: pick(record, ["vehicleId"], pick(vehicle, ["vehicleId", "id"])),
      plateNumber: pick(record, ["plate", "licensePlate", "plateNumber"], pick(vehicle, ["plate", "licensePlate", "plateNumber"])),
      vin: pick(record, ["vin"], pick(vehicle, ["vin"])),
      brand: pick(record, ["brand", "vehicleBrand"], pick(vehicle, ["brand"])),
      model: pick(record, ["model", "modelName", "vehicleModel"], pick(vehicle, ["model", "modelName", "name"])),
      year: pick(record, ["year", "manufactureYear"], pick(vehicle, ["year", "manufactureYear"])),
      color: pick(record, ["color"], pick(vehicle, ["color"])),
      displacement: pick(record, ["displacement"], pick(vehicle, ["displacement"])),
      mileage: toAmount(pick(record, ["mileage", "mileageKm"], pick(vehicle, ["mileage", "mileageKm"]))),
      currentStatus: String(
        pick(record, ["currentStatus", "vehicleStatus"], pick(vehicle, ["currentStatus", "status"], "UNKNOWN")) || "UNKNOWN",
      ).toUpperCase(),
    },
  };
}

function pick(object, keys, fallback = "") {
  for (const key of keys) {
    if (object && object[key] !== undefined && object[key] !== null) {
      return object[key];
    }
  }
  return fallback;
}

function isValidRecord(record) {
  return Boolean(record?.procurementId && record?.vehicleId);
}

function compareDateDesc(left, right) {
  return String(right.procurementDate ?? "").localeCompare(String(left.procurementDate ?? ""));
}

function populateMonthFilter() {
  const select = getElement("procurementMonthFilter");
  if (!select) return;

  const months = [...new Set(
    procurementState.records.map((record) => getMonthKey(record.procurementDate)).filter(Boolean),
  )].sort((a, b) => b.localeCompare(a));

  select.innerHTML = [
    '<option value="">全部採購月份</option>',
    ...months.map((month) => `<option value="${escapeHtml(month)}">${escapeHtml(formatMonthLabel(month))}</option>`),
  ].join("");
}

function applyFilters() {
  const keyword = (getElement("procurementSearchInput")?.value ?? "").trim().toLowerCase();
  const month = getElement("procurementMonthFilter")?.value ?? "";
  const status = getElement("procurementConditionFilter")?.value ?? "";

  procurementState.filteredRecords = procurementState.records.filter((record) => {
    const vehicle = record.vehicle;
    const searchable = [
      record.procurementId,
      record.vehicleId,
      vehicle.plateNumber,
      vehicle.vin,
      vehicle.brand,
      vehicle.model,
      vehicle.year,
      record.sellerName,
      record.buyerEmployeeName,
      record.buyerEmployeeId,
      record.procurementStatus,
    ].filter(Boolean).join(" ").toLowerCase();

    return (
      (!keyword || searchable.includes(keyword)) &&
      (!month || getMonthKey(record.procurementDate) === month) &&
      (!status || vehicle.currentStatus === status)
    );
  });

  procurementState.currentPage = 1;
  renderCurrentPage();
}

function getTotalPages() {
  return Math.max(1, Math.ceil(procurementState.filteredRecords.length / procurementState.pageSize));
}

function renderCurrentPage() {
  const totalRecords = procurementState.filteredRecords.length;
  const totalPages = getTotalPages();
  procurementState.currentPage = Math.min(Math.max(1, procurementState.currentPage), totalPages);

  const startIndex = (procurementState.currentPage - 1) * procurementState.pageSize;
  const endIndex = Math.min(startIndex + procurementState.pageSize, totalRecords);
  const pageRecords = procurementState.filteredRecords.slice(startIndex, endIndex);

  renderTable(pageRecords);
  renderPagination(totalPages);
  setText(
    "procurementResultInfo",
    totalRecords
      ? `顯示 ${startIndex + 1} - ${endIndex} 筆，共 ${totalRecords} 筆採購案件`
      : "共 0 筆採購案件",
  );
}

function renderPagination(totalPages) {
  const container = getElement("procurementPagination");
  if (!container) return;

  const current = procurementState.currentPage;
  const pages = getVisiblePageNumbers(current, totalPages);
  const previousDisabled = current <= 1;
  const nextDisabled = current >= totalPages;

  container.innerHTML = `
    <button class="p-2 rounded text-on-surface-variant flex items-center justify-center erp-page ${previousDisabled ? "opacity-40 cursor-not-allowed" : "hover:bg-surface-container-low"}"
      data-page-action="previous" type="button" ${previousDisabled ? "disabled" : ""} aria-label="上一頁">
      <span class="material-symbols-outlined text-[20px]">chevron_left</span>
    </button>
    ${pages.map((page) => `
      <button class="w-9 h-9 rounded font-label-md text-label-md flex items-center justify-center erp-page ${page === current ? "is-active bg-primary-container text-white" : "text-on-surface-variant hover:bg-surface-container-low"}"
        data-page-number="${page}" type="button" aria-label="第 ${page} 頁" ${page === current ? 'aria-current="page"' : ""}>${page}</button>
    `).join("")}
    <button class="p-2 rounded text-on-surface-variant flex items-center justify-center erp-page ${nextDisabled ? "opacity-40 cursor-not-allowed" : "hover:bg-surface-container-low"}"
      data-page-action="next" type="button" ${nextDisabled ? "disabled" : ""} aria-label="下一頁">
      <span class="material-symbols-outlined text-[20px]">chevron_right</span>
    </button>`;
}

function getVisiblePageNumbers(current, total) {
  if (total <= 7) return Array.from({ length: total }, (_, index) => index + 1);
  const start = Math.max(1, Math.min(current - 3, total - 6));
  return Array.from({ length: 7 }, (_, index) => start + index);
}

function renderTable(records) {
  const body = getElement("procurementTableBody");
  if (!body) return;

  if (!records.length) {
    body.innerHTML = '<tr><td class="px-6 py-12 text-center text-on-surface-variant" colspan="7">查無符合條件的採購案件</td></tr>';
    return;
  }

  body.innerHTML = records.map(renderRow).join("");
}

function renderRow(record) {
  const vehicle = record.vehicle;
  const vehicleName = [vehicle.brand, vehicle.model].filter(Boolean).join(" ") || "未命名車輛";
  const vehicleMeta = [vehicle.year, vehicle.plateNumber, vehicle.color].filter(Boolean).join("｜");
  const status = getVehicleStatusConfig(vehicle.currentStatus);

  return `
    <tr class="border-b border-surface-border hover:bg-surface-container-low/30 transition-colors" data-row-id="${escapeHtml(record.procurementId)}">
      <td class="procurement-id-cell py-3 px-4 font-medium" title="${escapeHtml(record.procurementId)}">${escapeHtml(record.procurementId)}</td>
      <td class="procurement-vehicle-data-cell py-3 px-4">
        <div class="procurement-vehicle-cell">
          <a class="procurement-vehicle-thumb" href="../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(record.vehicleId)}" aria-label="查看車輛資料">
            <span class="material-symbols-outlined flex w-full h-full items-center justify-center text-on-surface-variant">directions_car</span>
          </a>
          <div class="min-w-0">
            <a class="procurement-vehicle-name hover:text-gold-accent" href="../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(record.vehicleId)}">${escapeHtml(vehicleName)}</a>
            <span class="procurement-vehicle-meta">${escapeHtml(vehicleMeta || record.vehicleId)}</span>
          </div>
        </div>
      </td>
      <td class="procurement-price-cell py-3 px-4 text-right font-semibold tabular-nums">${formatNumber(record.purchasePrice)}</td>
      <td class="procurement-date-cell py-3 px-4">${escapeHtml(formatDate(record.procurementDate))}</td>
      <td class="procurement-person-data-cell py-3 px-4">
        <div class="procurement-person-cell">
          <span class="procurement-person-name">${escapeHtml(record.buyerEmployeeName || "未指派")}</span>
          <span class="procurement-person-code">${escapeHtml(record.buyerEmployeeId || "—")}</span>
        </div>
      </td>
      <td class="procurement-status-cell py-3 px-4"><span class="erp-badge ${status.badgeClass}">${escapeHtml(status.label)}</span></td>
      <td class="procurement-action-cell py-3 px-2 text-center">
        <button class="erp-btn-sm is-secondary" data-modal-open="viewModal" data-record-id="${escapeHtml(record.procurementId)}" type="button">查看</button>
      </td>
    </tr>`;
}

function openViewModal(procurementId) {
  const record = procurementState.records.find((item) => item.procurementId === procurementId);
  if (!record) {
    showToast(`找不到採購案件 ${procurementId}`, "error");
    return;
  }

  const vehicle = record.vehicle;
  const vehicleName = [vehicle.brand, vehicle.model].filter(Boolean).join(" ") || "未命名車輛";
  const status = getVehicleStatusConfig(vehicle.currentStatus);

  setText("viewModalSubtitle", `${record.procurementId}｜${vehicle.plateNumber || "—"}`);
  setText("view-vehicle-name", vehicleName);
  setText(
    "view-vehicle-meta",
    [vehicle.year, vehicle.plateNumber, vehicle.color, vehicle.mileage ? `${formatNumber(vehicle.mileage)} km` : ""]
      .filter(Boolean)
      .join("｜"),
  );
  setText("view-vehicle-id", `車輛編號 ${record.vehicleId}`);
  renderStatusBadge("view-vehicle-status", status);
  renderStatusBadge("view-vehicle-condition", status);

  const link = getElement("view-vehicle-link");
  if (link) {
    link.hidden = false;
    link.href = `../vehicle-management/vehicle-management-detail.html?id=${encodeURIComponent(record.vehicleId)}`;
  }

  setText("view-purchase-price", formatCurrency(record.purchasePrice));
  setText("view-purchase-date", formatDate(record.procurementDate));
  setText("view-trade-in", record.tradeIn ? "是" : "否");
  setText("view-trade-in-price", record.tradeIn ? formatCurrency(record.tradeInAmount) : "不適用");
  setText("view-owner-name", record.sellerName || "—");
  setText("view-owner-id", record.sellerIdentificationNumber || "—");
  setText("view-procurement-officer", `${record.buyerEmployeeName || "未指派"}｜${record.buyerEmployeeId || "—"}`);
  setText(
    "view-created-by",
    record.approvedByEmployeeName
      ? `審核：${record.approvedByEmployeeName}｜${record.approvedByEmployeeId || "—"}`
      : `案件狀態：${PROCUREMENT_STATUS_LABELS[record.procurementStatus] || record.procurementStatus || "—"}`,
  );
  setText("view-notes", record.note || "無");

  const image = getElement("view-vehicle-image");
  if (image) {
    image.hidden = false;
    image.alt = `${vehicleName} 車輛照片`;
    image.onerror = () => {
      image.hidden = true;
      image.removeAttribute("src");
    };
    image.src = `/assets/images/vehicles/${encodeURIComponent(record.vehicleId)}/main.jpg`;
  }

  openModal("viewModal");
}

function getVehicleStatusConfig(code) {
  return VEHICLE_STATUS_CONFIG[code] ?? VEHICLE_STATUS_CONFIG.UNKNOWN;
}

function renderStatusBadge(id, config) {
  const element = getElement(id);
  if (!element) return;
  element.textContent = config.label;
  element.className = `erp-badge ${config.badgeClass}`;
}

function exportCsv() {
  const records = procurementState.filteredRecords;
  if (!records.length) {
    showToast("目前沒有可匯出的採購案件", "error");
    return;
  }

  const rows = [[
    "採購案件編號", "車輛編號", "車牌", "VIN", "廠牌", "車型", "車輛狀態",
    "採購價格", "採購日期", "採購經辦人", "案件狀態", "賣方", "備註",
  ], ...records.map((record) => [
    record.procurementId,
    record.vehicleId,
    record.vehicle.plateNumber,
    record.vehicle.vin,
    record.vehicle.brand,
    record.vehicle.model,
    getVehicleStatusConfig(record.vehicle.currentStatus).label,
    record.purchasePrice,
    record.procurementDate,
    `${record.buyerEmployeeName || ""}｜${record.buyerEmployeeId || ""}`,
    PROCUREMENT_STATUS_LABELS[record.procurementStatus] || record.procurementStatus,
    record.sellerName,
    record.note,
  ])];

  downloadCsv("procurement-cases.csv", rows);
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
  const body = getElement("procurementTableBody");
  if (body) body.innerHTML = '<tr><td class="px-6 py-12 text-center text-on-surface-variant" colspan="7">正在從 API 載入採購案件...</td></tr>';
}

function renderLoadError(error) {
  const body = getElement("procurementTableBody");
  if (body) {
    body.innerHTML = `<tr><td class="px-6 py-12 text-center text-error" colspan="7"><div class="flex flex-col items-center gap-2"><span class="material-symbols-outlined">error</span><span>採購案件 API 載入失敗，請確認 Spring Boot 與資料庫連線。</span></div></td></tr>`;
  }
  setText("procurementResultInfo", `載入失敗：${error.message}`);
}

function openModal(name) {
  const modal = document.querySelector(`[data-modal="${name}"]`);
  if (!modal) return;
  modal.classList.remove("hidden");
  modal.classList.add("flex");
  document.body.classList.add("overflow-hidden");
}

function closeModal(name) {
  const modal = document.querySelector(`[data-modal="${name}"]`);
  if (!modal) return;
  modal.classList.add("hidden");
  modal.classList.remove("flex");
  if (!document.querySelector("[data-modal].flex")) document.body.classList.remove("overflow-hidden");
}

function showToast(message, type = "success") {
  const toast = getElement("erp-action-toast");
  if (!toast) return;
  toast.textContent = message;
  toast.className = `erp-action-toast ${type === "error" ? "is-error" : "is-success"}`;
  toast.classList.add("is-visible");
  window.clearTimeout(toast._timer);
  toast._timer = window.setTimeout(() => toast.classList.remove("is-visible"), 2800);
}

function getMonthKey(value) {
  const match = String(value ?? "").match(/^(\d{4})-(\d{2})/);
  return match ? `${match[1]}-${match[2]}` : "";
}

function formatMonthLabel(monthKey) {
  const match = String(monthKey).match(/^(\d{4})-(\d{2})$/);
  return match ? `${match[1]} 年 ${Number(match[2])} 月` : monthKey;
}

function formatDate(value) {
  const match = String(value ?? "").match(/^(\d{4})-(\d{2})-(\d{2})/);
  return match ? `${match[1]}/${match[2]}/${match[3]}` : String(value ?? "—");
}

function formatCurrency(value) { return `NT$ ${formatNumber(value)}`; }
function formatNumber(value) {
  const number = Number(value);
  return Number.isFinite(number) ? number.toLocaleString("zh-TW") : "0";
}
function toAmount(value) {
  const number = Number(value);
  return Number.isFinite(number) ? number : 0;
}
function escapeCsvCell(value) { return `"${String(value ?? "").replaceAll('"', '""')}"`; }
function setText(id, value) { const element = getElement(id); if (element) element.textContent = value; }
function getElement(id) { return document.getElementById(id); }
function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}
