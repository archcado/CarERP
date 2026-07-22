import {
  assignCustomerToSalesperson,
  getCustomerAssignments,
  getCustomers,
  getSalespersons,
  getSalesDictionaries,
  getSalesOpportunities,
  reassignCustomerToSalesperson,
  resetCustomerAssignmentDemoData,
  selectPrimaryOpportunity,
  validateSalesDataIntegrity,
} from "../../assets/js/services/sales-data-service.js";

const queryParams = new URLSearchParams(window.location.search);
const isDemoMode = queryParams.get("demo") === "1";

const state = {
  salespersons: [],
  customers: [],
  assignments: [],
  opportunities: [],
  dictionaries: null,
  assignmentSummary: null,

  customerRows: [],
  filteredRows: [],

  statusFilter: "unassigned",
  searchInputDraft: "",
  searchKeyword: "",
  sortMode: "createdAtDesc",

  currentPage: 1,
  pageSize: 10,

  activeCustomerId: null,
  assignmentDraft: null,
  assignmentModalStep: 1,
  isAssignmentDiscardOpen: false,
  isSaving: false,
  isResetConfirmOpen: false,
  isResetting: false,
  isAutoAssignModalOpen: false,
  isAutoAssigning: false,
  autoAssignmentDraft: null,
  isDemoMode,

  salespersonMap: new Map(),
  salespersonLoadMap: new Map(),
  activeSalespersons: [],
  sourceLabelMap: new Map(),
  stageLabelMap: new Map(),
  stageOrderMap: new Map(),
  isLoading: false,
  loadError: null,
};

function clearAssignmentDraft() {
  state.activeCustomerId = null;
  state.assignmentDraft = null;
}

function setText(id, value) {
  const element = document.getElementById(id);
  if (!element) return;
  element.textContent = value;
}

function setHidden(id, shouldHide) {
  const element = document.getElementById(id);
  if (!element) return;
  element.classList.toggle("hidden", shouldHide);
}

function toSafeLowerCase(value) {
  return String(value ?? "").toLowerCase();
}

function parseDateOrNull(value) {
  if (!value) return null;
  const parsed = new Date(value);
  if (Number.isNaN(parsed.getTime())) {
    return null;
  }
  return parsed;
}

function formatDateTime(value) {
  const parsed = parseDateOrNull(value);
  if (!parsed) return "—";
  return new Intl.DateTimeFormat("zh-TW", {
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  }).format(parsed);
}

function getDisplayValue(value, fallback = "—") {
  if (value === null || value === undefined || value === "") {
    return fallback;
  }
  return String(value);
}

// 此頁專用的來源顯示名稱，兼容資料庫 camelCase 與舊版前端代碼。
const CUSTOMER_SOURCE_LABELS = new Map([
  ["officialWebsite", "官方網站"],
  ["website", "官方網站"],
  ["googleSearch", "Google 搜尋"],
  ["google", "Google 搜尋"],
  ["facebook", "Facebook 廣告"],
  ["instagram", "Instagram"],
  ["lineOfficial", "LINE 官方帳號"],
  ["line", "LINE 官方帳號"],
  ["walkIn", "門市來客"],
  ["customerReferral", "客戶轉介"],
  ["referral", "客戶轉介"],
  ["event", "活動名單"],
  ["other", "其他"],
  ["auto8891", "8891 汽車平台"],
  ["sumPlatform", "SUM 汽車平台"],
  ["hotPlatform", "HOT 大聯盟"],
  ["phoneInquiry", "電話來詢"],
]);

function getCustomerSourceLabel(sourceCode) {
  if (sourceCode === null || sourceCode === undefined || sourceCode === "") {
    return "—";
  }

  const code = String(sourceCode).trim();
  return CUSTOMER_SOURCE_LABELS.get(code) || state.sourceLabelMap.get(code) || code;
}

function getPreferredVehicleLabel(customer) {
  if (!customer.preferredBrand || !customer.preferredModel) {
    return "尚未設定";
  }
  return `${customer.preferredBrand} ${customer.preferredModel}`;
}

function updatePageStateMessage(message = "") {
  setText("pageStateMessage", message);
  setHidden("pageStateMessage", !message);
}

function updateAssignmentStatusMessage(message = "", isError = false) {
  const element = document.getElementById("assignmentStatusMessage");
  if (!element) return;
  element.textContent = message;
  element.classList.toggle("hidden", !message);
  element.classList.toggle("text-error", Boolean(message) && isError);
  element.classList.toggle("text-on-surface-variant", !isError);
}

function buildSalespersonLoadMap(customerRows) {
  const map = new Map();
  for (const row of customerRows) {
    if (!row.isAssigned || !row.currentSalespersonId) continue;
    map.set(row.currentSalespersonId, (map.get(row.currentSalespersonId) || 0) + 1);
  }
  return map;
}

function getCurrentAssignmentMap(assignments) {
  const map = new Map();
  for (const assignment of assignments) {
    if (!assignment.isCurrent) continue;
    map.set(assignment.customerId, assignment);
  }
  return map;
}

function getOpportunityMapByCustomer(opportunities) {
  const map = new Map();
  for (const opportunity of opportunities) {
    const list = map.get(opportunity.customerId) || [];
    list.push(opportunity);
    map.set(opportunity.customerId, list);
  }
  return map;
}

function deriveCustomerRows() {
  const currentAssignmentMap = getCurrentAssignmentMap(state.assignments);
  const opportunitiesByCustomer = getOpportunityMapByCustomer(state.opportunities);

  const rows = state.customers
    .filter((customer) => customer.customerStatus === "active")
    .map((customer) => {
      const currentAssignment = currentAssignmentMap.get(customer.customerId) || null;
      const currentSalesperson =
        currentAssignment && state.salespersonMap.get(currentAssignment.salespersonId)
          ? state.salespersonMap.get(currentAssignment.salespersonId)
          : null;
      const primaryOpportunity = selectPrimaryOpportunity(
        opportunitiesByCustomer.get(customer.customerId) || [],
      );
      const opportunityStageCode = primaryOpportunity?.stage || null;

      return {
        customerId: customer.customerId,
        name: customer.name,
        phone: customer.phone,
        email: customer.email,
        preferredVehicleLabel: getPreferredVehicleLabel(customer),
        preferredBrand: customer.preferredBrand,
        preferredModel: customer.preferredModel,
        customerSource: customer.customerSource,
        customerSourceLabel: getCustomerSourceLabel(customer.customerSource),
        opportunityStage: opportunityStageCode,
        opportunityStageCode,
        opportunityStageLabel: opportunityStageCode
          ? state.stageLabelMap.get(opportunityStageCode) || opportunityStageCode
          : "尚無商機",
        opportunityStageOrder: opportunityStageCode
          ? (state.stageOrderMap.get(opportunityStageCode) ?? null)
          : null,
        opportunityStatus: primaryOpportunity?.status || null,
        createdAt: customer.createdAt,

        currentAssignmentId: currentAssignment?.assignmentId || null,
        currentSalespersonId: currentAssignment?.salespersonId || null,
        currentSalespersonName: currentSalesperson?.name || "尚未分配",
        assignedAt: currentAssignment?.assignedAt || null,

        isAssigned: Boolean(currentAssignment),
        canAssign: !currentAssignment,
        canReassign: Boolean(currentAssignment),
      };
    });

  rows.sort((a, b) => {
    const timeA = parseDateOrNull(a.createdAt)?.getTime() || 0;
    const timeB = parseDateOrNull(b.createdAt)?.getTime() || 0;
    if (timeB !== timeA) return timeB - timeA;
    return a.customerId.localeCompare(b.customerId, "en");
  });
  return rows;
}

function rebuildDerivedState() {
  state.salespersonMap = new Map(state.salespersons.map((item) => [item.salespersonId, item]));
  state.customerRows = deriveCustomerRows();
  state.salespersonLoadMap = buildSalespersonLoadMap(state.customerRows);
  state.activeSalespersons = [...state.salespersons]
    .filter((salesperson) => salesperson.employmentStatus === "active")
    .sort((a, b) => {
      const loadA = state.salespersonLoadMap.get(a.salespersonId) || 0;
      const loadB = state.salespersonLoadMap.get(b.salespersonId) || 0;
      if (loadA !== loadB) return loadA - loadB;
      return a.salespersonId.localeCompare(b.salespersonId, "en");
    });
}

function renderKpis() {
  const assignedCount = Number(state.assignmentSummary?.assignedCustomers ?? 0);
  const unassignedCount = Number(state.assignmentSummary?.unassignedCustomers ?? 0);
  const totalCustomers = Number(state.assignmentSummary?.totalCustomers ?? 0);
  const activeSalespersonCount = state.activeSalespersons.length;
  const averageLoad =
    activeSalespersonCount > 0
      ? Number((assignedCount / activeSalespersonCount).toFixed(1))
      : 0;

  setText("totalCustomersKpi", String(totalCustomers));
  setText("unassignedCustomersKpi", String(unassignedCount));
  setText("assignedCustomersKpi", String(assignedCount));
  setText("activeEmployeesKpi", String(activeSalespersonCount));
  setText("averageLoadKpi", String(averageLoad));
}

async function getCustomerAssignmentSummary() {
  const response = await fetch("/api/sales/customer-assignments/summary", {
    headers: { Accept: "application/json" },
  });

  if (!response.ok) {
    throw new Error(`客戶分配統計載入失敗（HTTP ${response.status}）`);
  }

  const summary = await response.json();
  const totalCustomers = Number(summary?.totalCustomers);
  const assignedCustomers = Number(summary?.assignedCustomers);
  const unassignedCustomers = Number(summary?.unassignedCustomers);

  if (
    !Number.isInteger(totalCustomers) ||
    !Number.isInteger(assignedCustomers) ||
    !Number.isInteger(unassignedCustomers) ||
    totalCustomers < 0 ||
    assignedCustomers < 0 ||
    unassignedCustomers < 0 ||
    totalCustomers !== assignedCustomers + unassignedCustomers
  ) {
    throw new Error("客戶分配統計資料不一致");
  }

  return { totalCustomers, assignedCustomers, unassignedCustomers };
}


function getRowSortTime(value) {
  return parseDateOrNull(value)?.getTime() || 0;
}

function sortCustomerRows(rows) {
  const sortMode = state.sortMode || "createdAtDesc";
  const sortedRows = [...rows];

  const byCustomerIdAsc = (a, b) => a.customerId.localeCompare(b.customerId, "en");
  const byCustomerIdDesc = (a, b) => b.customerId.localeCompare(a.customerId, "en");

  sortedRows.sort((a, b) => {
    if (sortMode === "customerIdAsc") {
      return byCustomerIdAsc(a, b);
    }

    if (sortMode === "customerIdDesc") {
      return byCustomerIdDesc(a, b);
    }

    if (sortMode === "employeeAsc") {
      const employeeA = a.isAssigned
        ? `${getDisplayValue(a.currentSalespersonName)} ${getDisplayValue(a.currentSalespersonId)}`
        : "未分配";
      const employeeB = b.isAssigned
        ? `${getDisplayValue(b.currentSalespersonName)} ${getDisplayValue(b.currentSalespersonId)}`
        : "未分配";
      const employeeCompare = employeeA.localeCompare(employeeB, "zh-Hant");
      if (employeeCompare !== 0) return employeeCompare;
      return byCustomerIdAsc(a, b);
    }

    if (sortMode === "assignedAtDesc") {
      const assignedTimeB = getRowSortTime(b.assignedAt);
      const assignedTimeA = getRowSortTime(a.assignedAt);
      if (assignedTimeB !== assignedTimeA) return assignedTimeB - assignedTimeA;
      return byCustomerIdAsc(a, b);
    }

    if (sortMode === "assignedAtAsc") {
      const assignedTimeA = getRowSortTime(a.assignedAt);
      const assignedTimeB = getRowSortTime(b.assignedAt);
      if (assignedTimeA !== assignedTimeB) return assignedTimeA - assignedTimeB;
      return byCustomerIdAsc(a, b);
    }

    const createdTimeB = getRowSortTime(b.createdAt);
    const createdTimeA = getRowSortTime(a.createdAt);
    if (createdTimeB !== createdTimeA) return createdTimeB - createdTimeA;
    return byCustomerIdAsc(a, b);
  });

  return sortedRows;
}

function formatPercent(value) {
  if (!Number.isFinite(value)) return "0.0";
  return Number(value.toFixed(1)).toFixed(1);
}

function formatNumber(value, digits = 1) {
  if (!Number.isFinite(value)) return "0";
  return Number(value.toFixed(digits)).toString();
}

function createLoadShareBar({
  salespersonName,
  salespersonShare,
  otherAssignedShare,
  unassignedShare,
}) {
  const wrapper = document.createElement("div");
  wrapper.className = "space-y-2";

  const legend = document.createElement("div");
  legend.className =
    "flex flex-col lg:flex-row lg:items-center lg:justify-between gap-2 font-body-sm text-body-sm";

  const createLegendItem = (label, color, className = "text-on-surface-variant") => {
    const item = document.createElement("div");
    item.className = `flex items-center gap-2 ${className}`;

    const dot = document.createElement("span");
    dot.className = "inline-block h-2.5 w-2.5 rounded-full border border-surface-border";
    dot.style.backgroundColor = color;

    const text = document.createElement("span");
    text.textContent = label;

    item.appendChild(dot);
    item.appendChild(text);
    return item;
  };

  legend.appendChild(
    createLegendItem(
      `${salespersonName} ${formatPercent(salespersonShare)}%`,
      "#775A19",
      "text-primary",
    ),
  );
  legend.appendChild(
    createLegendItem(
      `其他已分配 ${formatPercent(otherAssignedShare)}%`,
      "#D2C3BE",
    ),
  );
  legend.appendChild(
    createLegendItem(
      `尚未分配 ${formatPercent(unassignedShare)}%`,
      "#F3ECEA",
    ),
  );

  const bar = document.createElement("div");
  bar.className =
    "h-4 w-full overflow-hidden rounded-full border border-surface-border bg-surface-container-high flex";
  bar.setAttribute(
    "aria-label",
    `${salespersonName} 占總客戶 ${formatPercent(salespersonShare)}%，其他已分配 ${formatPercent(otherAssignedShare)}%，尚未分配 ${formatPercent(unassignedShare)}%`,
  );

  const createSegment = (share, color) => {
    const segment = document.createElement("div");
    segment.className = "h-full";
    segment.style.width = `${Math.max(0, Math.min(100, share))}%`;
    segment.style.backgroundColor = color;
    return segment;
  };

  bar.appendChild(createSegment(salespersonShare, "#775A19"));
  bar.appendChild(createSegment(otherAssignedShare, "#D2C3BE"));
  bar.appendChild(createSegment(unassignedShare, "#F3ECEA"));

  wrapper.appendChild(legend);
  wrapper.appendChild(bar);

  return wrapper;
}

function getTargetLoadConfig(deltaFromTarget, recommendedAssignable) {
  if (deltaFromTarget > 0.5) {
    return {
      className: "erp-badge is-warning",
      text: `高於目標 +${formatNumber(deltaFromTarget)}`,
      advice: "目前已高於目標平均，後續派案可降低優先度",
    };
  }

  if (deltaFromTarget < -0.5) {
    return {
      className: "erp-badge is-success",
      text: `低於目標 ${formatNumber(deltaFromTarget)}`,
      advice:
        recommendedAssignable > 0
          ? `建議可再分配約 ${recommendedAssignable} 位`
          : "仍低於目標，但暫無明確可分配空間",
    };
  }

  return {
    className: "erp-badge is-neutral",
    text: "接近目標",
    advice: "目前接近目標平均負載",
  };
}

function renderSalespersonLoadOverview() {
  const tableBody = document.getElementById("employeeLoadTableBody");
  const summary = document.getElementById("employeeLoadSummaryText");
  if (!tableBody) return;

  tableBody.replaceChildren();

  if (state.isLoading) {
    if (summary) summary.textContent = "正在載入業務負載資料。";
    const tr = document.createElement("tr");
    const td = document.createElement("td");
    td.colSpan = 6;
    td.className =
      "py-3 px-4 text-center font-body-sm text-body-sm text-on-surface-variant whitespace-nowrap";
    td.textContent = "業務負載資料載入中…";
    tr.appendChild(td);
    tableBody.appendChild(tr);
    return;
  }

  if (state.loadError) {
    if (summary) summary.textContent = "業務負載資料載入失敗，請重新整理頁面。";
    const tr = document.createElement("tr");
    const td = document.createElement("td");
    td.colSpan = 6;
    td.className =
      "py-3 px-4 text-center font-body-sm text-body-sm text-on-surface-variant whitespace-nowrap";
    td.textContent = "業務負載資料載入失敗，請重新整理頁面後再試。";
    tr.appendChild(td);
    tableBody.appendChild(tr);
    return;
  }

  if (state.activeSalespersons.length === 0) {
    if (summary) summary.textContent = "目前沒有可分配業務。";
    const tr = document.createElement("tr");
    const td = document.createElement("td");
    td.colSpan = 6;
    td.className =
      "py-3 px-4 text-center font-body-sm text-body-sm text-on-surface-variant whitespace-nowrap";
    td.textContent = "尚未建立可分配的 active 業務資料。";
    tr.appendChild(td);
    tableBody.appendChild(tr);
    return;
  }

  const totalCustomerCount = state.customerRows.length;
  const assignedCount = state.customerRows.filter((row) => row.isAssigned).length;
  const unassignedCount = Math.max(0, totalCustomerCount - assignedCount);
  const currentAverageLoad =
    state.activeSalespersons.length > 0
      ? assignedCount / state.activeSalespersons.length
      : 0;
  const targetAverageLoad =
    state.activeSalespersons.length > 0
      ? totalCustomerCount / state.activeSalespersons.length
      : 0;

  if (summary) {
    summary.textContent =
      `目前平均每位業務負責 ${formatNumber(currentAverageLoad)} 位已分配客戶；` +
      `若納入 ${unassignedCount} 位待分配客戶，目標平均約 ${formatNumber(targetAverageLoad)} 位。`;
  }

  const loadItems = state.activeSalespersons
    .map((salesperson) => {
      const load = getSalespersonLoad(salesperson.salespersonId);
      const salespersonShare =
        totalCustomerCount > 0 ? (load / totalCustomerCount) * 100 : 0;
      const otherAssignedShare =
        totalCustomerCount > 0
          ? (Math.max(0, assignedCount - load) / totalCustomerCount) * 100
          : 0;
      const unassignedShare =
        totalCustomerCount > 0 ? (unassignedCount / totalCustomerCount) * 100 : 0;
      const deltaFromTarget = load - targetAverageLoad;
      const recommendedAssignable = Math.max(
        0,
        Math.round(targetAverageLoad - load),
      );

      return {
        salesperson,
        load,
        salespersonShare,
        otherAssignedShare,
        unassignedShare,
        deltaFromTarget: Number(deltaFromTarget.toFixed(1)),
        recommendedAssignable,
      };
    })
    .sort((a, b) => {
      if (b.load !== a.load) return b.load - a.load;
      return a.salesperson.salespersonId.localeCompare(b.salesperson.salespersonId, "en");
    });

  for (const item of loadItems) {
    const detailId = `salesperson-load-detail-${item.salesperson.salespersonId}`;
    const badgeConfig = getTargetLoadConfig(
      item.deltaFromTarget,
      item.recommendedAssignable,
    );

    const tr = document.createElement("tr");
    tr.className =
      "border-b border-surface-border hover:bg-surface-container-low/30 transition-colors";

    const employeeCell = document.createElement("td");
    employeeCell.className = "py-3 px-4 whitespace-nowrap";
    const name = document.createElement("div");
    name.className = "font-semibold text-primary";
    name.textContent = item.salesperson.name;
    const meta = document.createElement("div");
    meta.className = "font-label-sm text-label-sm text-on-surface-variant";
    meta.textContent = item.salesperson.salespersonId;
    employeeCell.appendChild(name);
    employeeCell.appendChild(meta);

    const loadCell = document.createElement("td");
    loadCell.className = "py-3 px-4 whitespace-nowrap";
    loadCell.textContent = `${item.load} 位客戶`;

    const shareCell = document.createElement("td");
    shareCell.className = "py-3 px-4 whitespace-nowrap";
    shareCell.textContent = `${formatPercent(item.salespersonShare)}%`;

    const deltaCell = document.createElement("td");
    deltaCell.className = "py-3 px-4 whitespace-nowrap";
    const badge = document.createElement("span");
    badge.className = badgeConfig.className;
    badge.textContent = badgeConfig.text;
    deltaCell.appendChild(badge);

    const adviceCell = document.createElement("td");
    adviceCell.className = "py-3 px-4 text-on-surface-variant";
    adviceCell.textContent = badgeConfig.advice;

    const actionCell = document.createElement("td");
    actionCell.className = "py-3 px-4 text-right whitespace-nowrap";
    const expandButton = document.createElement("button");
    expandButton.type = "button";
    expandButton.className = "erp-btn-sm is-secondary";
    expandButton.dataset.action = "toggle-salesperson-load-detail";
    expandButton.dataset.targetId = detailId;
    expandButton.setAttribute("aria-expanded", "false");
    expandButton.setAttribute("aria-controls", detailId);
    expandButton.textContent = "展開";
    actionCell.appendChild(expandButton);

    tr.appendChild(employeeCell);
    tr.appendChild(loadCell);
    tr.appendChild(shareCell);
    tr.appendChild(deltaCell);
    tr.appendChild(adviceCell);
    tr.appendChild(actionCell);

    const detailTr = document.createElement("tr");
    detailTr.id = detailId;
    detailTr.className = "hidden border-b border-surface-border bg-surface-container-low/30";

    const detailTd = document.createElement("td");
    detailTd.colSpan = 6;
    detailTd.className = "px-4 py-4";

    const detailWrap = document.createElement("div");
    detailWrap.className =
      "rounded-lg border border-surface-border bg-surface-elevated px-4 py-4 space-y-4";

    const detailHeader = document.createElement("div");
    detailHeader.className =
      "flex flex-col lg:flex-row lg:items-start lg:justify-between gap-3";

    const detailTitleWrap = document.createElement("div");
    const detailTitle = document.createElement("p");
    detailTitle.className = "font-semibold text-primary";
    detailTitle.textContent = `${item.salesperson.name} 負載占比與派案空間`;
    const detailMeta = document.createElement("p");
    detailMeta.className = "font-body-sm text-body-sm text-on-surface-variant mt-1";
    detailMeta.textContent =
      `目前負責 ${item.load} 位；總客戶 ${totalCustomerCount} 位；` +
      `已分配 ${assignedCount} 位；待分配 ${unassignedCount} 位；` +
      `目標平均約 ${formatNumber(targetAverageLoad)} 位。`;
    detailTitleWrap.appendChild(detailTitle);
    detailTitleWrap.appendChild(detailMeta);

    const formula = document.createElement("p");
    formula.className =
      "font-body-sm text-body-sm text-on-surface-variant bg-surface-container-low rounded px-3 py-2";
    formula.textContent =
      totalCustomerCount > 0
        ? `${item.load} ÷ ${totalCustomerCount} × 100 = ${formatPercent(item.salespersonShare)}%`
        : "目前沒有可納入計算的客戶。";

    detailHeader.appendChild(detailTitleWrap);
    detailHeader.appendChild(formula);

    const shareBar = createLoadShareBar({
      salespersonName: item.salesperson.name,
      salespersonShare: item.salespersonShare,
      otherAssignedShare: item.otherAssignedShare,
      unassignedShare: item.unassignedShare,
    });

    const explanation = document.createElement("p");
    explanation.className = "font-body-sm text-body-sm text-on-surface-variant";
    explanation.textContent =
      `深色區塊代表 ${item.salesperson.name} 已負責客戶占總客戶比例，` +
      "中間色塊代表其他業務已負責客戶，淺色區塊代表尚未分配客戶。";

    detailWrap.appendChild(detailHeader);
    detailWrap.appendChild(shareBar);
    detailWrap.appendChild(explanation);
    detailTd.appendChild(detailWrap);
    detailTr.appendChild(detailTd);

    tableBody.appendChild(tr);
    tableBody.appendChild(detailTr);
  }
}

function applyFiltersAndRender() {
  const keyword = toSafeLowerCase(state.searchKeyword);

  state.filteredRows = state.customerRows.filter((row) => {
    const matchesStatus =
      state.statusFilter === "all" ||
      (state.statusFilter === "unassigned" && !row.isAssigned) ||
      (state.statusFilter === "assigned" && row.isAssigned);

    if (!matchesStatus) return false;

    if (!keyword) return true;
    const searchable = [
      row.customerId,
      row.name,
      row.phone,
      row.email,
      row.preferredBrand,
      row.preferredModel,
      row.currentSalespersonName,
      row.currentSalespersonId,
    ]
      .map((value) => toSafeLowerCase(value))
      .join(" ");
    return searchable.includes(keyword);
  });

  state.filteredRows = sortCustomerRows(state.filteredRows);

  const totalPages = getTotalPages();
  if (state.currentPage > totalPages) {
    state.currentPage = totalPages;
  }
  if (state.currentPage < 1) {
    state.currentPage = 1;
  }

  renderKpis();
  renderSalespersonLoadOverview();
  renderStatusFilterButtons();
  renderRows();
  renderResultCount();
  renderPagination();
  updateAutoAssignmentButtonState();
  updatePageStateMessage("");
}

function renderStatusFilterButtons() {
  const buttonMap = [
    { id: "filterAllButton", value: "all" },
    { id: "filterUnassignedButton", value: "unassigned" },
    { id: "filterAssignedButton", value: "assigned" },
  ];

  for (const item of buttonMap) {
    const button = document.getElementById(item.id);
    if (!button) continue;
    const isActive = state.statusFilter === item.value;
    button.classList.toggle("is-primary", isActive);
    button.classList.toggle("is-secondary", !isActive);
  }
}

function createStatusBadge(row) {
  const span = document.createElement("span");
  if (!row.isAssigned) {
    span.className = "erp-badge is-neutral";
    span.textContent = "未分配";
    return span;
  }

  const salesperson = row.currentSalespersonId
    ? state.salespersonMap.get(row.currentSalespersonId) || null
    : null;

  if (!salesperson) {
    span.className = "erp-badge is-danger";
    span.textContent = "資料異常";
    return span;
  }

  if (salesperson.employmentStatus === "inactive") {
    span.className = "erp-badge is-warning";
    span.textContent = "待重新分配";
    return span;
  }

  if (salesperson.employmentStatus === "resigned") {
    span.className = "erp-badge is-neutral";
    span.textContent = "待重新分配";
    return span;
  }

  span.className = "erp-badge is-success";
  span.textContent = "已分配";
  return span;
}

function createActionButton(row) {
  const button = document.createElement("button");
  button.type = "button";
  button.className = "erp-btn-sm is-secondary";
  button.dataset.action = "open-assignment-modal";
  button.dataset.customerId = row.customerId;
  const isBusy = state.isSaving || state.isResetting || state.isAutoAssigning;
  button.disabled = isBusy;
  button.textContent = isBusy
    ? "處理中…"
    : row.isAssigned
      ? "變更業務"
      : "指派業務";
  return button;
}

function getTotalPages() {
  return Math.max(1, Math.ceil(state.filteredRows.length / state.pageSize));
}

function getCurrentPageRows() {
  const startIndex = (state.currentPage - 1) * state.pageSize;
  return state.filteredRows.slice(startIndex, startIndex + state.pageSize);
}

function renderRows() {
  const tableBody = document.getElementById("customerTableBody");
  if (!tableBody) return;
  tableBody.replaceChildren();

  if (state.isLoading) {
    const tr = document.createElement("tr");
    tr.className =
      "border-b border-surface-border hover:bg-surface-container-low/30 transition-colors";
    const td = document.createElement("td");
    td.colSpan = 7;
    td.className =
      "py-3 px-4 text-center font-body-sm text-body-sm text-on-surface-variant whitespace-nowrap";
    td.textContent = "客戶分配資料載入中…";
    tr.appendChild(td);
    tableBody.appendChild(tr);
    return;
  }

  if (state.loadError) {
    const tr = document.createElement("tr");
    tr.className =
      "border-b border-surface-border hover:bg-surface-container-low/30 transition-colors";
    const td = document.createElement("td");
    td.colSpan = 7;
    td.className =
      "py-3 px-4 text-center font-body-sm text-body-sm text-on-surface-variant whitespace-nowrap";
    td.textContent = "客戶分配資料載入失敗，請重新整理頁面後再試。";
    tr.appendChild(td);
    tableBody.appendChild(tr);
    return;
  }

  if (state.filteredRows.length === 0) {
    const tr = document.createElement("tr");
    tr.className =
      "border-b border-surface-border hover:bg-surface-container-low/30 transition-colors";
    const td = document.createElement("td");
    td.colSpan = 7;
    td.className =
      "py-3 px-4 text-center font-body-sm text-body-sm text-on-surface-variant whitespace-nowrap";
    td.textContent =
      state.customerRows.length === 0
        ? "目前沒有符合條件的客戶"
        : "找不到符合條件的客戶資料";
    tr.appendChild(td);
    tableBody.appendChild(tr);
    return;
  }

  const pageRows = getCurrentPageRows();
  for (const row of pageRows) {
    const tr = document.createElement("tr");
    tr.className =
      "border-b border-surface-border hover:bg-surface-container-low/30 transition-colors";

    const idCell = document.createElement("td");
    idCell.className = "py-3 px-4 font-medium text-primary whitespace-nowrap";
    idCell.textContent = row.customerId;

    const nameCell = document.createElement("td");
    nameCell.className = "py-3 px-4 whitespace-nowrap";
    const nameDiv = document.createElement("div");
    nameDiv.className = "font-semibold text-primary";
    nameDiv.textContent = getDisplayValue(row.name);
    const sourceDiv = document.createElement("div");
    sourceDiv.className = "font-label-sm text-label-sm text-on-surface-variant";
    sourceDiv.textContent = `來源：${getDisplayValue(row.customerSourceLabel)}`;
    nameCell.appendChild(nameDiv);
    nameCell.appendChild(sourceDiv);

    const contactCell = document.createElement("td");
    contactCell.className = "py-3 px-4 whitespace-nowrap";
    const phoneDiv = document.createElement("div");
    phoneDiv.textContent = `電話：${getDisplayValue(row.phone)}`;
    const emailDiv = document.createElement("div");
    emailDiv.className = "font-label-sm text-label-sm text-on-surface-variant";
    emailDiv.textContent = `Email：${getDisplayValue(row.email)}`;
    contactCell.appendChild(phoneDiv);
    contactCell.appendChild(emailDiv);

    const vehicleCell = document.createElement("td");
    vehicleCell.className = "py-3 px-4 whitespace-nowrap";
    vehicleCell.textContent = getDisplayValue(row.preferredVehicleLabel, "尚未設定");

    const ownerCell = document.createElement("td");
    ownerCell.className = "py-3 px-4 whitespace-nowrap";
    ownerCell.textContent = row.isAssigned
      ? `${getDisplayValue(row.currentSalespersonName)}（${getDisplayValue(row.currentSalespersonId)}）`
      : "尚未分配";

    const statusCell = document.createElement("td");
    statusCell.className = "py-3 px-4 text-center whitespace-nowrap";
    statusCell.appendChild(createStatusBadge(row));

    const actionCell = document.createElement("td");
    actionCell.className = "py-3 px-4 text-right whitespace-nowrap";
    const actionWrap = document.createElement("div");
    actionWrap.className = "erp-table-actions";
    actionWrap.appendChild(createActionButton(row));
    actionCell.appendChild(actionWrap);

    tr.appendChild(idCell);
    tr.appendChild(nameCell);
    tr.appendChild(contactCell);
    tr.appendChild(vehicleCell);
    tr.appendChild(ownerCell);
    tr.appendChild(statusCell);
    tr.appendChild(actionCell);
    tableBody.appendChild(tr);
  }
}

function renderResultCount() {
  const resultCount = document.getElementById("assignmentTableResultCount");
  if (!resultCount) return;

  if (state.isLoading) {
    resultCount.textContent = "載入中";
    return;
  }

  const total = state.filteredRows.length;
  if (total === 0) {
    resultCount.textContent = "顯示 0–0 筆，共 0 筆記錄";
    return;
  }

  const start = (state.currentPage - 1) * state.pageSize + 1;
  const end = Math.min(start + state.pageSize - 1, total);
  resultCount.textContent = `顯示 ${start}–${end} 筆，共 ${total} 筆記錄`;
}

function renderPagination() {
  const pagination = document.getElementById("assignmentTablePagination");
  if (!pagination) return;

  pagination.replaceChildren();
  const totalRows = state.filteredRows.length;
  const totalPages = getTotalPages();
  pagination.classList.toggle("hidden", totalPages <= 1 || totalRows === 0);
  if (totalPages <= 1 || totalRows === 0) {
    return;
  }

  const createNavButton = (iconName, page, disabled, ariaLabel) => {
    const button = document.createElement("button");
    button.type = "button";
    button.dataset.page = String(page);
    button.className = `p-2 rounded text-on-surface-variant flex items-center justify-center erp-page ${
      disabled ? "opacity-50 cursor-not-allowed" : "hover:bg-surface-container-low"
    }`;
    button.disabled = disabled;
    button.setAttribute("aria-label", ariaLabel);
    const icon = document.createElement("span");
    icon.className = "material-symbols-outlined text-[20px]";
    icon.textContent = iconName;
    button.appendChild(icon);
    return button;
  };

  pagination.appendChild(
    createNavButton("chevron_left", state.currentPage - 1, state.currentPage <= 1, "上一頁"),
  );

  for (let pageNumber = 1; pageNumber <= totalPages; pageNumber += 1) {
    const button = document.createElement("button");
    button.type = "button";
    button.dataset.page = String(pageNumber);
    button.className =
      pageNumber === state.currentPage
        ? "w-8 h-8 rounded bg-gold-accent text-surface font-label-md text-label-md flex items-center justify-center erp-page is-active"
        : "w-8 h-8 rounded text-on-surface-variant hover:bg-surface-container-low font-label-md text-label-md flex items-center justify-center transition-colors erp-page";
    button.textContent = String(pageNumber);
    button.setAttribute("aria-label", `前往第 ${pageNumber} 頁`);
    if (pageNumber === state.currentPage) {
      button.setAttribute("aria-current", "page");
    }
    pagination.appendChild(button);
  }

  pagination.appendChild(
    createNavButton(
      "chevron_right",
      state.currentPage + 1,
      state.currentPage >= totalPages,
      "下一頁",
    ),
  );
}

function updateAssignmentStepper(step) {
  const indicator1 = document.getElementById("assignmentStepIndicator1");
  const indicator2 = document.getElementById("assignmentStepIndicator2");
  const label1 = document.getElementById("assignmentStepLabel1");
  const label2 = document.getElementById("assignmentStepLabel2");
  const progressLine = document.getElementById("assignmentStepProgressLine");

  if (indicator1) {
    indicator1.textContent = step === 2 ? "✓" : "1";
    indicator1.className =
      "flex h-8 w-8 items-center justify-center rounded-full bg-gold-accent text-sm font-semibold text-white";
    if (step === 1) {
      indicator1.setAttribute("aria-current", "step");
    } else {
      indicator1.removeAttribute("aria-current");
    }
  }

  if (indicator2) {
    indicator2.textContent = "2";
    indicator2.className =
      step === 2
        ? "flex h-8 w-8 items-center justify-center rounded-full bg-gold-accent text-sm font-semibold text-white"
        : "flex h-8 w-8 items-center justify-center rounded-full border border-outline-variant bg-surface text-sm font-semibold text-on-surface-variant";
    if (step === 2) {
      indicator2.setAttribute("aria-current", "step");
    } else {
      indicator2.removeAttribute("aria-current");
    }
  }

  if (label1) {
    label1.className =
      step === 1
        ? "mt-2 text-sm font-semibold text-primary"
        : "mt-2 text-sm font-medium text-on-surface-variant";
  }
  if (label2) {
    label2.className =
      step === 2
        ? "mt-2 text-sm font-semibold text-primary"
        : "mt-2 text-sm font-medium text-on-surface-variant";
  }
  if (progressLine) {
    progressLine.classList.toggle("w-0", step !== 2);
    progressLine.classList.toggle("w-full", step === 2);
  }
}

function setAssignmentModalStep(step) {
  const normalizedStep = step === 2 ? 2 : 1;
  state.assignmentModalStep = normalizedStep;

  setHidden("assignmentStepOne", normalizedStep !== 1);
  setHidden("assignmentStepTwo", normalizedStep !== 2);
  setHidden("assignmentStepOneActions", normalizedStep !== 1);
  setHidden("assignmentStepTwoActions", normalizedStep !== 2);

  setText(
    "assignmentModalDescription",
    normalizedStep === 1
      ? "第一步先選擇負責業務，下一步再確認分配內容。"
      : "請再次確認客戶、負責業務與負載變化後再儲存。",
  );

  updateAssignmentStepper(normalizedStep);
  updateModalSaveButtonState();
}

function renderAssignmentConfirmation() {
  const draft = state.assignmentDraft;
  if (!draft) return false;

  const row = state.customerRows.find((item) => item.customerId === draft.customerId);
  const selectedSalesperson = state.salespersonMap.get(draft.selectedSalespersonId) || null;
  if (!row || !selectedSalesperson) return false;

  const beforeText = row.isAssigned
    ? `${getDisplayValue(row.currentSalespersonName)}（${getDisplayValue(row.currentSalespersonId)}）`
    : "尚未分配";
  const afterText = `${selectedSalesperson.name}（${selectedSalesperson.salespersonId}）`;

  setText("modalConfirmCustomer", `${row.name}（${row.customerId}）`);
  setText("modalConfirmBefore", beforeText);
  setText("modalConfirmAfter", afterText);

  if (draft.mode === "reassign" && row.currentSalespersonId) {
    const currentBefore = getSalespersonLoad(row.currentSalespersonId);
    const targetBefore = getSalespersonLoad(selectedSalesperson.salespersonId);
    setText(
      "modalConfirmLoad",
      `${row.currentSalespersonName}：${currentBefore} 位 → ${Math.max(0, currentBefore - 1)} 位；` +
        `${selectedSalesperson.name}：${targetBefore} 位 → ${targetBefore + 1} 位`,
    );
  } else {
    const targetBefore = getSalespersonLoad(selectedSalesperson.salespersonId);
    setText(
      "modalConfirmLoad",
      `${selectedSalesperson.name}：${targetBefore} 位 → ${targetBefore + 1} 位`,
    );
  }

  setText("modalConfirmValidationMessage", "");
  setHidden("modalConfirmValidationMessage", true);
  return true;
}

function handleAssignmentNextStep() {
  const validation = validateAssignmentDraft();
  if (!validation.isValid) {
    updateModalSaveButtonState();
    return;
  }

  if (!renderAssignmentConfirmation()) {
    setText("modalValidationMessage", "無法建立確認內容，請重新選擇負責業務。");
    setHidden("modalValidationMessage", false);
    return;
  }

  setAssignmentModalStep(2);
}

function openAssignmentDiscardModal() {
  const modal = document.getElementById("assignmentDiscardModal");
  if (!modal || state.isSaving) return;
  state.isAssignmentDiscardOpen = true;
  modal.classList.remove("hidden");
  modal.classList.add("flex");
}

function closeAssignmentDiscardModal() {
  const modal = document.getElementById("assignmentDiscardModal");
  if (!modal) return;
  state.isAssignmentDiscardOpen = false;
  modal.classList.add("hidden");
  modal.classList.remove("flex");
}

function closeAssignmentModal({ clearDraft = true, force = false } = {}) {
  const modal = document.getElementById("assignmentModal");
  if (!modal) return;
  if (state.isSaving && !force) return;

  closeAssignmentDiscardModal();
  modal.classList.add("hidden");
  modal.classList.remove("flex");
  document.body.style.overflow = "";
  setAssignmentModalStep(1);

  if (clearDraft) {
    clearAssignmentDraft();
  }

  setText("modalValidationMessage", "");
  setHidden("modalValidationMessage", true);
  setText("modalConfirmValidationMessage", "");
  setHidden("modalConfirmValidationMessage", true);
}

function requestCloseAssignmentModal() {
  const modal = document.getElementById("assignmentModal");
  if (!modal || !modal.classList.contains("flex") || state.isSaving) return;

  if (state.assignmentDraft?.isDirty) {
    openAssignmentDiscardModal();
    return;
  }

  closeAssignmentModal({ clearDraft: true });
}

function setResetConfirmError(message = "") {
  setText("resetConfirmErrorMessage", message);
  setHidden("resetConfirmErrorMessage", !message);
}

function setResetControlsLoading(isLoading) {
  const resetButton = document.getElementById("resetAssignmentDemoButton");
  const cancelButton = document.getElementById("resetCancelButton");
  const confirmButton = document.getElementById("resetConfirmButton");
  if (resetButton) {
    resetButton.disabled = isLoading;
  }
  if (cancelButton) {
    cancelButton.disabled = isLoading;
  }
  if (confirmButton) {
    confirmButton.disabled = isLoading;
    confirmButton.textContent = isLoading ? "重置中…" : "確認重置";
  }
}

function openResetConfirmationModal() {
  if (!state.isDemoMode) return;
  if (state.isSaving || state.isAutoAssigning) {
    updateAssignmentStatusMessage("目前正在處理客戶分配，請稍後再試。", true);
    return;
  }
  const modal = document.getElementById("resetConfirmModal");
  if (!modal) return;

  state.isResetConfirmOpen = true;
  setResetConfirmError("");
  setHidden("resetDraftWarningMessage", !state.assignmentDraft);
  modal.classList.remove("hidden");
  modal.classList.add("flex");
  document.body.style.overflow = "hidden";
}

function closeResetConfirmationModal({ force = false } = {}) {
  const modal = document.getElementById("resetConfirmModal");
  if (!modal) return;
  if (state.isResetting && !force) return;

  state.isResetConfirmOpen = false;
  modal.classList.add("hidden");
  modal.classList.remove("flex");
  setResetConfirmError("");
  if (!document.getElementById("assignmentModal")?.classList.contains("flex")) {
    document.body.style.overflow = "";
  }
}

function configureDemoModeUi() {
  const resetButton = document.getElementById("resetAssignmentDemoButton");
  if (!resetButton) return;
  if (state.isDemoMode) {
    resetButton.hidden = false;
  } else {
    resetButton.hidden = true;
  }
}

function getSalespersonLoad(salespersonId) {
  return state.salespersonLoadMap.get(salespersonId) || 0;
}

function validateAssignmentDraft() {
  const draft = state.assignmentDraft;
  if (!draft) {
    return { isValid: false, message: "找不到分配草稿。" };
  }

  const row = state.customerRows.find((item) => item.customerId === draft.customerId);
  if (!row) {
    return { isValid: false, message: "找不到客戶資料。" };
  }
  if (!draft.selectedSalespersonId) {
    return { isValid: false, message: "請先選擇新負責業務。" };
  }

  const targetSalesperson = state.salespersonMap.get(draft.selectedSalespersonId);
  if (!targetSalesperson) {
    return { isValid: false, message: "新負責業務不存在。" };
  }
  if (targetSalesperson.employmentStatus !== "active") {
    return { isValid: false, message: "停用業務不可接受新分配。" };
  }
  if (state.isSaving) {
    return { isValid: false, message: "儲存中，請稍候。" };
  }
  if (state.isResetting) {
    return { isValid: false, message: "重置展示資料進行中，請稍候。" };
  }

  if (draft.mode === "assign") {
    if (row.currentAssignmentId) {
      return { isValid: false, message: "此客戶已有目前分配，請改用重新分配流程。" };
    }
  } else {
    if (!row.currentAssignmentId || !row.currentSalespersonId) {
      return { isValid: false, message: "此客戶目前沒有可重新分配的分配資料。" };
    }
    if (draft.selectedSalespersonId === row.currentSalespersonId) {
      return { isValid: false, message: "新負責業務與目前負責業務相同" };
    }
  }
  if (!draft.isDirty) {
    return { isValid: false, message: "目前尚無待儲存變更。" };
  }

  return { isValid: true, message: "", row, targetSalesperson };
}

function updateModalSaveButtonState() {
  const nextButton = document.getElementById("modalNextButton");
  const saveButton = document.getElementById("modalSaveButton");
  const validationMessageElement = document.getElementById("modalValidationMessage");
  const confirmValidationElement = document.getElementById(
    "modalConfirmValidationMessage",
  );
  if (!nextButton || !saveButton || !validationMessageElement) return;

  const validation = validateAssignmentDraft();
  const isStepOne = state.assignmentModalStep === 1;
  const isStepTwo = state.assignmentModalStep === 2;

  nextButton.disabled = !isStepOne || !validation.isValid || state.isSaving;
  saveButton.disabled = !isStepTwo || !validation.isValid || state.isSaving;

  validationMessageElement.textContent = validation.message;
  setHidden(
    "modalValidationMessage",
    !isStepOne || validation.isValid,
  );

  if (confirmValidationElement) {
    confirmValidationElement.textContent = validation.message;
    setHidden(
      "modalConfirmValidationMessage",
      !isStepTwo || validation.isValid,
    );
  }
}

function renderModalPreview() {
  const draft = state.assignmentDraft;
  if (!draft) return;

  const row = state.customerRows.find((item) => item.customerId === draft.customerId);
  if (!row) return;

  const selectedSalesperson =
    draft.selectedSalespersonId && state.salespersonMap.get(draft.selectedSalespersonId)
      ? state.salespersonMap.get(draft.selectedSalespersonId)
      : null;
  const currentSalesperson =
    row.currentSalespersonId && state.salespersonMap.get(row.currentSalespersonId)
      ? state.salespersonMap.get(row.currentSalespersonId)
      : null;

  setText("modalPreviewText", "");
  setText("modalLoadPreviewText", "");

  if (!selectedSalesperson) {
    return;
  }

  const beforeText = row.isAssigned
    ? `${getDisplayValue(currentSalesperson?.name)}（${getDisplayValue(row.currentSalespersonId)}）`
    : "尚未分配";
  const afterText = `${selectedSalesperson.name}（${selectedSalesperson.salespersonId}）`;
  setText("modalPreviewText", `分配前：${beforeText} → 分配後：${afterText}`);

  if (draft.mode === "reassign" && currentSalesperson) {
    const currentBefore = getSalespersonLoad(currentSalesperson.salespersonId);
    const currentAfter =
      draft.selectedSalespersonId === currentSalesperson.salespersonId
        ? currentBefore
        : currentBefore - 1;
    const targetBefore = getSalespersonLoad(selectedSalesperson.salespersonId);
    const targetAfter =
      draft.selectedSalespersonId === currentSalesperson.salespersonId
        ? targetBefore
        : targetBefore + 1;
    setText(
      "modalLoadPreviewText",
      `${currentSalesperson.name}：${currentBefore} 位 → ${currentAfter} 位；${selectedSalesperson.name}：${targetBefore} 位 → ${targetAfter} 位`,
    );
  } else {
    const targetBefore = getSalespersonLoad(selectedSalesperson.salespersonId);
    setText(
      "modalLoadPreviewText",
      `${selectedSalesperson.name}：${targetBefore} 位 → ${targetBefore + 1} 位`,
    );
  }
}

function handleModalAssigneeChange(salespersonId) {
  if (!state.assignmentDraft) return;
  state.assignmentDraft.selectedSalespersonId = salespersonId;
  state.assignmentDraft.isDirty =
    state.assignmentDraft.mode === "reassign"
      ? Boolean(salespersonId && salespersonId !== state.assignmentDraft.currentSalespersonId)
      : Boolean(salespersonId);

  renderModalPreview();
  updateModalSaveButtonState();
}

function populateModalAssigneeOptions(row) {
  const select = document.getElementById("modalAssigneeSelect");
  if (!select) return;

  select.replaceChildren();
  const defaultOption = document.createElement("option");
  defaultOption.value = "";
  defaultOption.textContent = "請選擇業務";
  select.appendChild(defaultOption);

  for (const salesperson of state.activeSalespersons) {
    const option = document.createElement("option");
    option.value = salesperson.salespersonId;
    const load = getSalespersonLoad(salesperson.salespersonId);
    option.textContent = `${salesperson.name}（目前 ${load} 位）`;
    select.appendChild(option);
  }

  if (row.isAssigned && row.currentSalespersonId) {
    select.value = row.currentSalespersonId;
    handleModalAssigneeChange(row.currentSalespersonId);
    state.assignmentDraft.isDirty = false;
    updateModalSaveButtonState();
    return;
  }

  select.value = "";
  handleModalAssigneeChange("");
}

function openAssignmentModal(customerId) {
  const row = state.customerRows.find((item) => item.customerId === customerId);
  const modal = document.getElementById("assignmentModal");
  if (!row || !modal) return;

  state.activeCustomerId = customerId;
  state.assignmentDraft = {
    mode: row.isAssigned ? "reassign" : "assign",
    customerId: row.customerId,
    currentAssignmentId: row.currentAssignmentId,
    currentSalespersonId: row.currentSalespersonId,
    selectedSalespersonId: "",
    createdAt: new Date().toISOString(),
    isDirty: false,
  };

  setText("assignmentModalTitle", row.isAssigned ? "變更負責業務" : "指派負責業務");
  setAssignmentModalStep(1);
  setText("modalCustomerId", row.customerId);
  setText("modalCustomerName", row.name);
  setText("modalCustomerPhone", getDisplayValue(row.phone));
  setText("modalCustomerVehicle", getDisplayValue(row.preferredVehicleLabel, "尚未設定"));
  if (row.isAssigned) {
    setText(
      "modalCurrentAssignment",
      `目前負責業務：${row.currentSalespersonName}（${row.currentSalespersonId}）`,
    );
    setText("modalCurrentAssignedAt", `目前分配時間：${formatDateTime(row.assignedAt)}`);
  } else {
    setText("modalCurrentAssignment", "目前負責業務：尚未分配");
    setText("modalCurrentAssignedAt", "");
  }

  populateModalAssigneeOptions(row);
  modal.classList.remove("hidden");
  modal.classList.add("flex");
  document.body.style.overflow = "hidden";
}

function setModalSavingState(isSaving) {
  const saveButton = document.getElementById("modalSaveButton");
  const nextButton = document.getElementById("modalNextButton");
  const backButton = document.getElementById("modalBackButton");
  const cancelButton = document.getElementById("modalCancelButton");
  const closeButton = document.getElementById("assignmentModalCloseButton");
  const assigneeSelect = document.getElementById("modalAssigneeSelect");
  if (!saveButton || !nextButton || !backButton || !cancelButton || !assigneeSelect) {
    return;
  }

  saveButton.disabled = isSaving || saveButton.disabled;
  nextButton.disabled = isSaving || nextButton.disabled;
  backButton.disabled = isSaving;
  cancelButton.disabled = isSaving;
  assigneeSelect.disabled = isSaving;
  if (closeButton) closeButton.disabled = isSaving;
  saveButton.textContent = isSaving ? "儲存中…" : "確認並儲存";
}

async function handleSaveAssignment() {
  const validation = validateAssignmentDraft();
  if (!validation.isValid) {
    updateModalSaveButtonState();
    return;
  }
  if (!state.assignmentDraft) {
    return;
  }

  state.isSaving = true;
  setModalSavingState(true);
  applyFiltersAndRender();

  try {
    const draft = state.assignmentDraft;
    if (draft.mode === "assign") {
      await assignCustomerToSalesperson({
        customerId: draft.customerId,
        salespersonId: draft.selectedSalespersonId,
        assignmentSource: "manager",
      });
      updateAssignmentStatusMessage(
        `已將「${validation.row.name}」指派給「${validation.targetSalesperson.name}」。`,
      );
    } else {
      await reassignCustomerToSalesperson({
        customerId: draft.customerId,
        newSalespersonId: draft.selectedSalespersonId,
        note: "管理員重新分配",
      });
      updateAssignmentStatusMessage(
        `已將「${validation.row.name}」由「${validation.row.currentSalespersonName}」重新分配給「${validation.targetSalesperson.name}」。`,
      );
    }

    await initializePageData();
    closeAssignmentModal({ clearDraft: true, force: true });
  } catch (error) {
    console.error("儲存客戶分配失敗：", error);
    setText("modalValidationMessage", "儲存失敗，請確認資料後再試。");
    setHidden("modalValidationMessage", false);
    updateAssignmentStatusMessage("儲存失敗，請確認資料後再試。", true);
  } finally {
    state.isSaving = false;
    setModalSavingState(false);
    applyFiltersAndRender();
    updateModalSaveButtonState();
  }
}

async function initializePageData() {
  if (state.isDemoMode) {
    await validateSalesDataIntegrity();
  }

  const [
    salespersons,
    customers,
    assignments,
    opportunities,
    dictionaries,
    assignmentSummary,
  ] =
    await Promise.all([
      getSalespersons(),
      getCustomers(),
      getCustomerAssignments(),
      getSalesOpportunities(),
      getSalesDictionaries(),
      getCustomerAssignmentSummary(),
    ]);

  state.salespersons = salespersons;
  state.customers = customers;
  state.assignments = assignments;
  state.opportunities = opportunities;
  state.dictionaries = dictionaries;
  state.assignmentSummary = assignmentSummary;
  state.sourceLabelMap = new Map(
    (dictionaries.customerSources || []).map((item) => [item.code, item.label]),
  );
  state.stageLabelMap = new Map(
    (dictionaries.salesStages || []).map((item) => [item.code, item.label]),
  );
  state.stageOrderMap = new Map(
    (dictionaries.salesStages || []).map((item) => [item.code, item.order]),
  );

  rebuildDerivedState();
  configureDemoModeUi();
}

async function refreshPageData() {
  await initializePageData();
  applyFiltersAndRender();
}

function clearAutoAssignmentDraft() {
  state.autoAssignmentDraft = null;
}

function getAutoAssignmentUnassignedRows() {
  return state.customerRows
    .filter((row) => !row.isAssigned)
    .sort((a, b) => {
      const timeA = getRowSortTime(a.createdAt);
      const timeB = getRowSortTime(b.createdAt);
      if (timeB !== timeA) return timeB - timeA;
      return a.customerId.localeCompare(b.customerId, "en");
    });
}

function buildAutoAssignmentPlan() {
  const activeSalespersons = state.activeSalespersons;
  const unassignedRows = getAutoAssignmentUnassignedRows();
  const totalCustomerCount = state.customerRows.length;
  const assignedCount = state.customerRows.filter((row) => row.isAssigned).length;
  const targetAverageLoad =
    activeSalespersons.length > 0 ? totalCustomerCount / activeSalespersons.length : 0;

  if (activeSalespersons.length === 0) {
    return {
      isValid: false,
      message: "目前沒有可分配業務，無法執行一鍵平均分配。",
      assignments: [],
      summaries: [],
      totalCustomerCount,
      assignedCount,
      unassignedCount: unassignedRows.length,
      targetAverageLoad,
    };
  }

  if (unassignedRows.length === 0) {
    return {
      isValid: false,
      message: "目前沒有待分配客戶，不需要執行一鍵平均分配。",
      assignments: [],
      summaries: activeSalespersons.map((salesperson) => {
        const beforeLoad = getSalespersonLoad(salesperson.salespersonId);
        return {
          salesperson,
          beforeLoad,
          plannedCount: 0,
          afterLoad: beforeLoad,
          deltaAfter: Number((beforeLoad - targetAverageLoad).toFixed(1)),
        };
      }),
      totalCustomerCount,
      assignedCount,
      unassignedCount: 0,
      targetAverageLoad,
    };
  }

  const loadMap = new Map();
  const plannedCountMap = new Map();

  for (const salesperson of activeSalespersons) {
    loadMap.set(salesperson.salespersonId, getSalespersonLoad(salesperson.salespersonId));
    plannedCountMap.set(salesperson.salespersonId, 0);
  }

  const assignments = [];

  for (const row of unassignedRows) {
    const targetSalesperson = [...activeSalespersons].sort((a, b) => {
      const loadA = loadMap.get(a.salespersonId) || 0;
      const loadB = loadMap.get(b.salespersonId) || 0;
      if (loadA !== loadB) return loadA - loadB;
      return a.salespersonId.localeCompare(b.salespersonId, "en");
    })[0];

    const beforeLoad = loadMap.get(targetSalesperson.salespersonId) || 0;
    const afterLoad = beforeLoad + 1;

    assignments.push({
      customerId: row.customerId,
      customerName: row.name,
      salespersonId: targetSalesperson.salespersonId,
      salespersonName: targetSalesperson.name,
      beforeLoad,
      afterLoad,
    });

    loadMap.set(targetSalesperson.salespersonId, afterLoad);
    plannedCountMap.set(
      targetSalesperson.salespersonId,
      (plannedCountMap.get(targetSalesperson.salespersonId) || 0) + 1,
    );
  }

  const summaries = activeSalespersons
    .map((salesperson) => {
      const beforeLoad = getSalespersonLoad(salesperson.salespersonId);
      const plannedCount = plannedCountMap.get(salesperson.salespersonId) || 0;
      const afterLoad = loadMap.get(salesperson.salespersonId) || beforeLoad;
      return {
        salesperson,
        beforeLoad,
        plannedCount,
        afterLoad,
        deltaAfter: Number((afterLoad - targetAverageLoad).toFixed(1)),
      };
    })
    .sort((a, b) => {
      if (b.plannedCount !== a.plannedCount) return b.plannedCount - a.plannedCount;
      if (a.afterLoad !== b.afterLoad) return a.afterLoad - b.afterLoad;
      return a.salesperson.salespersonId.localeCompare(b.salesperson.salespersonId, "en");
    });

  return {
    isValid: true,
    message: `本次預計分配 ${assignments.length} 位待分配客戶。`,
    assignments,
    summaries,
    totalCustomerCount,
    assignedCount,
    unassignedCount: unassignedRows.length,
    targetAverageLoad,
  };
}

function renderAutoAssignmentPreview(plan) {
  const summary = document.getElementById("autoAssignmentSummary");
  const tableBody = document.getElementById("autoAssignmentPreviewTableBody");
  const confirmButton = document.getElementById("autoAssignmentConfirmButton");
  const errorMessage = document.getElementById("autoAssignmentErrorMessage");

  if (summary) {
    summary.textContent =
      `待分配客戶 ${plan.unassignedCount} 位；可分配業務 ${state.activeSalespersons.length} 位；` +
      `納入待分配後目標平均約 ${formatNumber(plan.targetAverageLoad)} 位。`;
  }

  if (tableBody) {
    tableBody.replaceChildren();

    if (plan.summaries.length === 0) {
      const tr = document.createElement("tr");
      const td = document.createElement("td");
      td.colSpan = 5;
      td.className = "py-3 px-4 text-center text-on-surface-variant";
      td.textContent = plan.message;
      tr.appendChild(td);
      tableBody.appendChild(tr);
    }

    for (const item of plan.summaries) {
      const tr = document.createElement("tr");
      tr.className = "border-b border-surface-border last:border-b-0";

      const employeeCell = document.createElement("td");
      employeeCell.className = "py-3 px-4 whitespace-nowrap";
      const name = document.createElement("div");
      name.className = "font-semibold text-primary";
      name.textContent = item.salesperson.name;
      const meta = document.createElement("div");
      meta.className = "font-label-sm text-label-sm text-on-surface-variant";
      meta.textContent = item.salesperson.salespersonId;
      employeeCell.appendChild(name);
      employeeCell.appendChild(meta);

      const beforeCell = document.createElement("td");
      beforeCell.className = "py-3 px-4 whitespace-nowrap";
      beforeCell.textContent = `${item.beforeLoad} 位`;

      const plannedCell = document.createElement("td");
      plannedCell.className = "py-3 px-4 whitespace-nowrap";
      plannedCell.textContent = `+${item.plannedCount} 位`;

      const afterCell = document.createElement("td");
      afterCell.className = "py-3 px-4 whitespace-nowrap";
      afterCell.textContent = `${item.afterLoad} 位`;

      const deltaCell = document.createElement("td");
      deltaCell.className = "py-3 px-4 whitespace-nowrap";
      const badge = document.createElement("span");
      const badgeConfig = getTargetLoadConfig(item.deltaAfter, 0);
      badge.className = badgeConfig.className;
      badge.textContent = badgeConfig.text;
      deltaCell.appendChild(badge);

      tr.appendChild(employeeCell);
      tr.appendChild(beforeCell);
      tr.appendChild(plannedCell);
      tr.appendChild(afterCell);
      tr.appendChild(deltaCell);
      tableBody.appendChild(tr);
    }
  }

  if (errorMessage) {
    errorMessage.textContent = plan.isValid ? "" : plan.message;
    errorMessage.classList.toggle("hidden", plan.isValid);
  }

  if (confirmButton) {
    confirmButton.disabled = !plan.isValid || state.isAutoAssigning;
  }
}

function setAutoAssignmentControlsLoading(isLoading) {
  const openButton = document.getElementById("autoAssignmentButton");
  const cancelButton = document.getElementById("autoAssignmentCancelButton");
  const confirmButton = document.getElementById("autoAssignmentConfirmButton");

  if (openButton) {
    openButton.disabled = isLoading || state.isSaving || state.isResetting;
    openButton.textContent = isLoading ? "分配中…" : "一鍵平均分配";
  }
  if (cancelButton) {
    cancelButton.disabled = isLoading;
  }
  if (confirmButton) {
    confirmButton.disabled = isLoading || !state.autoAssignmentDraft?.isValid;
    confirmButton.textContent = isLoading ? "分配中…" : "確認分配";
  }
}

function updateAutoAssignmentButtonState() {
  const button = document.getElementById("autoAssignmentButton");
  if (!button) return;

  const unassignedCount = state.customerRows.filter((row) => !row.isAssigned).length;
  const canAutoAssign =
    !state.isLoading &&
    !state.loadError &&
    !state.isSaving &&
    !state.isResetting &&
    !state.isAutoAssigning &&
    state.activeSalespersons.length > 0 &&
    unassignedCount > 0;

  button.disabled = !canAutoAssign;
  button.textContent = state.isAutoAssigning ? "分配中…" : "一鍵平均分配";
  button.title = canAutoAssign
    ? `依目前業務負載平均分配 ${unassignedCount} 位待分配客戶`
    : "目前沒有可執行一鍵分配的待分配客戶或可分配業務";
}

function openAutoAssignmentModal() {
  if (state.isSaving || state.isResetting || state.isAutoAssigning) {
    updateAssignmentStatusMessage("目前有作業正在處理中，請稍後再試。", true);
    return;
  }

  const modal = document.getElementById("autoAssignmentModal");
  if (!modal) return;

  const plan = buildAutoAssignmentPlan();
  state.autoAssignmentDraft = plan;
  state.isAutoAssignModalOpen = true;
  renderAutoAssignmentPreview(plan);

  modal.classList.remove("hidden");
  modal.classList.add("flex");
  document.body.style.overflow = "hidden";
}

function closeAutoAssignmentModal({ force = false } = {}) {
  const modal = document.getElementById("autoAssignmentModal");
  if (!modal) return;
  if (state.isAutoAssigning && !force) return;

  state.isAutoAssignModalOpen = false;
  modal.classList.add("hidden");
  modal.classList.remove("flex");
  clearAutoAssignmentDraft();

  if (!document.getElementById("assignmentModal")?.classList.contains("flex")) {
    document.body.style.overflow = "";
  }
}

async function handleConfirmAutoAssignment() {
  const plan = state.autoAssignmentDraft;
  if (!plan?.isValid || state.isAutoAssigning) {
    return;
  }

  state.isAutoAssigning = true;
  setAutoAssignmentControlsLoading(true);
  applyFiltersAndRender();

  try {
    for (const item of plan.assignments) {
      await assignCustomerToSalesperson({
        customerId: item.customerId,
        salespersonId: item.salespersonId,
        assignmentSource: "manager",
      });
    }

    await initializePageData();
    updateAssignmentStatusMessage(
      `一鍵平均分配完成，共分配 ${plan.assignments.length} 位客戶。`,
    );
    closeAutoAssignmentModal({ force: true });
  } catch (error) {
    console.error("一鍵平均分配失敗：", error);
    const message = "一鍵平均分配失敗，請重新整理頁面後確認分配狀態。";
    const errorMessage = document.getElementById("autoAssignmentErrorMessage");
    if (errorMessage) {
      errorMessage.textContent = message;
      errorMessage.classList.remove("hidden");
    }
    updateAssignmentStatusMessage(message, true);
  } finally {
    state.isAutoAssigning = false;
    setAutoAssignmentControlsLoading(false);
    applyFiltersAndRender();
  }
}


async function handleConfirmResetDemoData() {
  if (!state.isDemoMode || state.isResetting) {
    return;
  }
  if (state.isSaving) {
    setResetConfirmError("目前正在儲存客戶分配，請稍後再試。");
    return;
  }

  try {
    state.isResetting = true;
    setResetControlsLoading(true);
    setResetConfirmError("");
    applyFiltersAndRender();

    await resetCustomerAssignmentDemoData();

    closeAssignmentModal({ clearDraft: true });
    closeResetConfirmationModal({ force: true });
    clearAssignmentDraft();

    state.currentPage = 1;
    await initializePageData();

    updateAssignmentStatusMessage("展示資料已重置，客戶分配狀態已恢復。");
  } catch (error) {
    console.error("展示資料重置失敗：", error);
    setResetConfirmError("展示資料重置失敗，請重新整理頁面後再試。");
    updateAssignmentStatusMessage("展示資料重置失敗，請重新整理頁面後再試。", true);
  } finally {
    state.isResetting = false;
    setResetControlsLoading(false);
    applyFiltersAndRender();
  }
}

function bindEvents() {
  const tableBody = document.getElementById("customerTableBody");
  const salespersonLoadTableBody = document.getElementById("employeeLoadTableBody");
  const searchInput = document.getElementById("customerSearchInput");
  const searchForm = document.getElementById("customerSearchForm");
  const sortSelect = document.getElementById("assignmentSortSelect");
  const modal = document.getElementById("assignmentModal");
  const modalAssigneeSelect = document.getElementById("modalAssigneeSelect");
  const modalCloseButton = document.getElementById("assignmentModalCloseButton");
  const modalCancelButton = document.getElementById("modalCancelButton");
  const modalNextButton = document.getElementById("modalNextButton");
  const modalBackButton = document.getElementById("modalBackButton");
  const modalSaveButton = document.getElementById("modalSaveButton");
  const discardModal = document.getElementById("assignmentDiscardModal");
  const discardContinueButton = document.getElementById(
    "assignmentDiscardContinueButton",
  );
  const discardConfirmButton = document.getElementById(
    "assignmentDiscardConfirmButton",
  );
  const autoAssignmentButton = document.getElementById("autoAssignmentButton");
  const autoAssignmentModal = document.getElementById("autoAssignmentModal");
  const autoAssignmentCancelButton = document.getElementById("autoAssignmentCancelButton");
  const autoAssignmentConfirmButton = document.getElementById("autoAssignmentConfirmButton");
  const resetButton = document.getElementById("resetAssignmentDemoButton");
  const resetModal = document.getElementById("resetConfirmModal");
  const resetCancelButton = document.getElementById("resetCancelButton");
  const resetConfirmButton = document.getElementById("resetConfirmButton");
  const pagination = document.getElementById("assignmentTablePagination");

  if (tableBody) {
    tableBody.addEventListener("click", (event) => {
      const button = event.target.closest("[data-action='open-assignment-modal']");
      if (!button) return;
      const customerId = button.dataset.customerId || "";
      if (!customerId) return;
      updateAssignmentStatusMessage("");
      openAssignmentModal(customerId);
    });
  }

  if (salespersonLoadTableBody) {
    salespersonLoadTableBody.addEventListener("click", (event) => {
      const button = event.target.closest("[data-action='toggle-salesperson-load-detail']");
      if (!button) return;

      const targetId = button.dataset.targetId || "";
      const detailRow = targetId ? document.getElementById(targetId) : null;
      if (!detailRow) return;

      const willOpen = detailRow.classList.contains("hidden");
      detailRow.classList.toggle("hidden", !willOpen);
      button.setAttribute("aria-expanded", String(willOpen));
      button.textContent = willOpen ? "收合" : "展開";
    });
  }

  if (searchInput) {
    searchInput.value = state.searchInputDraft;
    searchInput.addEventListener("input", (event) => {
      state.searchInputDraft = event.target.value || "";
    });
  }

  if (searchForm) {
    searchForm.addEventListener("submit", (event) => {
      event.preventDefault();
      state.searchKeyword = state.searchInputDraft.trim();
      state.currentPage = 1;
      applyFiltersAndRender();
    });
  }

  if (sortSelect) {
    sortSelect.value = state.sortMode;
    sortSelect.addEventListener("change", (event) => {
      state.sortMode = event.target.value || "createdAtDesc";
      state.currentPage = 1;
      applyFiltersAndRender();
    });
  }

  for (const filterValue of ["all", "unassigned", "assigned"]) {
    const button = document.querySelector(`[data-status-filter="${filterValue}"]`);
    if (!button) continue;
    button.addEventListener("click", () => {
      state.statusFilter = filterValue;
      state.currentPage = 1;
      applyFiltersAndRender();
    });
  }

  if (autoAssignmentButton) {
    autoAssignmentButton.addEventListener("click", () => {
      openAutoAssignmentModal();
    });
  }

  if (autoAssignmentCancelButton) {
    autoAssignmentCancelButton.addEventListener("click", () => {
      closeAutoAssignmentModal();
    });
  }

  if (autoAssignmentConfirmButton) {
    autoAssignmentConfirmButton.addEventListener("click", async () => {
      await handleConfirmAutoAssignment();
    });
  }

  if (autoAssignmentModal) {
    autoAssignmentModal.addEventListener("click", (event) => {
      if (event.target === autoAssignmentModal) {
        closeAutoAssignmentModal();
      }
    });
  }

  if (resetButton) {
    resetButton.addEventListener("click", () => {
      if (!state.isDemoMode) {
        return;
      }
      openResetConfirmationModal();
    });
  }

  if (modalAssigneeSelect) {
    modalAssigneeSelect.addEventListener("change", (event) => {
      handleModalAssigneeChange(event.target.value || "");
    });
  }

  if (modalCloseButton) {
    modalCloseButton.addEventListener("click", () => {
      requestCloseAssignmentModal();
    });
  }

  if (modalCancelButton) {
    modalCancelButton.addEventListener("click", () => {
      requestCloseAssignmentModal();
    });
  }

  if (modalNextButton) {
    modalNextButton.addEventListener("click", () => {
      handleAssignmentNextStep();
    });
  }

  if (modalBackButton) {
    modalBackButton.addEventListener("click", () => {
      setAssignmentModalStep(1);
    });
  }

  if (modalSaveButton) {
    modalSaveButton.addEventListener("click", async () => {
      await handleSaveAssignment();
    });
  }

  if (discardContinueButton) {
    discardContinueButton.addEventListener("click", () => {
      closeAssignmentDiscardModal();
    });
  }

  if (discardConfirmButton) {
    discardConfirmButton.addEventListener("click", () => {
      closeAssignmentModal({ clearDraft: true, force: true });
    });
  }

  if (discardModal) {
    discardModal.addEventListener("click", (event) => {
      if (event.target === discardModal) {
        closeAssignmentDiscardModal();
      }
    });
  }

  if (modal) {
    modal.addEventListener("click", (event) => {
      if (event.target === modal) {
        requestCloseAssignmentModal();
      }
    });
  }

  if (resetCancelButton) {
    resetCancelButton.addEventListener("click", () => {
      closeResetConfirmationModal();
    });
  }

  if (resetConfirmButton) {
    resetConfirmButton.addEventListener("click", async () => {
      await handleConfirmResetDemoData();
    });
  }

  if (resetModal) {
    resetModal.addEventListener("click", (event) => {
      if (event.target === resetModal) {
        closeResetConfirmationModal();
      }
    });
  }

  if (pagination) {
    pagination.addEventListener("click", (event) => {
      const button = event.target.closest("[data-page]");
      if (!button || button.disabled) return;
      const nextPage = Number(button.dataset.page || "");
      if (!Number.isInteger(nextPage)) return;
      state.currentPage = nextPage;
      renderRows();
      renderResultCount();
      renderPagination();
    });
  }

  document.addEventListener("keydown", (event) => {
    if (state.isAutoAssignModalOpen && state.isAutoAssigning) {
      return;
    }
    if (state.isAutoAssignModalOpen && event.key === "Escape") {
      closeAutoAssignmentModal();
      return;
    }
    if (state.isResetConfirmOpen && state.isResetting) {
      return;
    }
    if (state.isResetConfirmOpen && event.key === "Escape") {
      closeResetConfirmationModal();
      return;
    }
    if (state.isAssignmentDiscardOpen && event.key === "Escape") {
      closeAssignmentDiscardModal();
      return;
    }
    if (event.key === "Escape") {
      requestCloseAssignmentModal();
    }
  });
}

document.addEventListener("DOMContentLoaded", async () => {
  state.isLoading = true;
  state.loadError = null;
  renderRows();
  renderSalespersonLoadOverview();
  renderResultCount();
  renderPagination();

  try {
    updatePageStateMessage("");
    await initializePageData();
    state.isLoading = false;
    state.loadError = null;
    bindEvents();
    applyFiltersAndRender();
    updatePageStateMessage("");
  } catch (error) {
    console.error(error);
    state.isLoading = false;
    state.loadError = error;
    state.customerRows = [];
    state.filteredRows = [];
    state.activeSalespersons = [];
    state.salespersonLoadMap = new Map();
    renderKpis();
    renderSalespersonLoadOverview();
    renderStatusFilterButtons();
    renderRows();
    renderResultCount();
    renderPagination();
    updateAutoAssignmentButtonState();
    updatePageStateMessage(
      "客戶分配資料載入失敗，請確認是否使用本機伺服器開啟頁面，並檢查 Console / Network 錯誤。",
    );
    updateAssignmentStatusMessage(
      "客戶分配資料載入失敗，請確認是否使用本機伺服器開啟頁面，並檢查 Console / Network 錯誤。",
      true,
    );
  }
});
