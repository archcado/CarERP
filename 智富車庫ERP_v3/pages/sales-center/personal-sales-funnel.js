import { getEmployees } from "../../assets/js/services/sales-data-service.js";

const FUNNEL_STAGES = Object.freeze([
  "已分配客戶",
  "需求已確認",
  "已到店體驗",
  "報價已送出",
  "合約已簽署",
  "交易已完成",
]);

const DISPLAY_MODES = Object.freeze({
  loading: "loading",
  notConnected: "not_connected",
  empty: "empty",
  ready: "ready",
  error: "error",
});

const EMPLOYMENT_STATUS_META = Object.freeze({
  active: { label: "在職", badgeClass: "is-success" },
  inactive: { label: "停用", badgeClass: "is-neutral" },
  resigned: { label: "已離職", badgeClass: "is-neutral" },
});

const state = {
  employees: [],
  scope: "all",
  selectedEmployeeId: null,
  selectedEmployeeName: null,
  isEmployeeLoading: false,
  employeeLoadError: null,
  dataConnected: false,
  viewState: null,
};

let employeeTableEventsBound = false;

function setText(id, value) {
  const element = document.getElementById(id);
  if (!element) return;
  element.textContent = value;
}

function setHidden(id, shouldHide) {
  const element = document.getElementById(id);
  if (!element) return;
  element.classList.toggle("is-hidden", shouldHide);
}

function createBaseViewState() {
  return {
    mode: DISPLAY_MODES.notConnected,
    dataConnected: false,
    activeEmployeeCount: null,
    completedDealCount: null,
    overallConversionRate: null,
    largestDropStage: null,
    stages: FUNNEL_STAGES.map((label) => ({ label, count: null })),
  };
}

function formatKpiValue(value) {
  if (value === null || value === undefined) return "—";
  return String(value);
}

function formatPercentValue(value) {
  if (value === null || value === undefined) return "—";
  if (typeof value !== "number" || Number.isNaN(value)) return "—";
  return `${value}%`;
}

function resolveStateMessage(viewState) {
  if (viewState.mode === DISPLAY_MODES.loading) {
    return { text: "銷售漏斗載入中…", level: "info" };
  }
  if (viewState.mode === DISPLAY_MODES.notConnected) {
    return { text: "尚未接入銷售階段歷程資料", level: "info" };
  }
  if (viewState.mode === DISPLAY_MODES.empty) {
    return { text: "目前沒有可分析的銷售商機", level: "info" };
  }
  if (viewState.mode === DISPLAY_MODES.error) {
    return { text: "銷售漏斗載入失敗，請稍後再試", level: "error" };
  }
  return { text: "", level: "info" };
}

function renderStateMessage(viewState) {
  const element = document.getElementById("funnelStateMessage");
  if (!element) return;

  const stateMessage = resolveStateMessage(viewState);
  const hasMessage = Boolean(stateMessage.text);
  element.classList.toggle("is-hidden", !hasMessage);
  element.classList.toggle("is-error", stateMessage.level === "error");
  element.textContent = stateMessage.text;
}

function renderLargestDropKpi(viewState) {
  const element = document.getElementById("funnelLargestDropStageKpi");
  if (!element) return;

  const stage = viewState.largestDropStage;
  if (!stage || !stage.from || !stage.to) {
    element.className =
      "funnel-kpi-stage funnel-kpi-text-value funnel-kpi-stage--pending";
    element.textContent = "尚待統計";
    return;
  }

  element.className = "funnel-kpi-stage funnel-kpi-text-value";
  element.innerHTML = `
    <span class="funnel-kpi-stage__from">${stage.from}</span>
    <span class="funnel-kpi-stage__arrow">→</span>
    <span class="funnel-kpi-stage__to">${stage.to}</span>
  `;
}

function renderFunnelStages(viewState) {
  viewState.stages.slice(0, 6).forEach((stage, index) => {
    const stageIndex = index + 1;
    setText(`funnelStageLabel${stageIndex}`, stage.label);
    setText(`funnelStageCount${stageIndex}`, formatKpiValue(stage.count));
  });
}

function renderAnalysisPanel(viewState) {
  setText(
    "overallConversionRate",
    formatPercentValue(viewState.overallConversionRate),
  );
  const largestDropText =
    viewState.largestDropStage &&
    viewState.largestDropStage.from &&
    viewState.largestDropStage.to
      ? `${viewState.largestDropStage.from} → ${viewState.largestDropStage.to}`
      : "尚待統計";
  setText("largestDropStage", largestDropText);
  setHidden("conversionAnalysisList", true);
}

function renderKpis(viewState) {
  setText("funnelSalespersonCount", formatKpiValue(viewState.activeEmployeeCount));
  setText("funnelMonthlyWonCount", formatKpiValue(viewState.completedDealCount));
  setText("funnelDealConversionRate", formatKpiValue(viewState.overallConversionRate));
  renderLargestDropKpi(viewState);
}

function renderFunnelViewState(viewState) {
  state.dataConnected = Boolean(viewState.dataConnected);
  setText(
    "funnelStatsScope",
    state.dataConnected
      ? "依目前商機階段分布呈現（非累積漏斗）"
      : "尚未接入銷售階段歷程資料",
  );
  renderStateMessage(viewState);
  renderKpis(viewState);
  renderFunnelStages(viewState);
  renderAnalysisPanel(viewState);
}

function buildViewStateByQuery() {
  const params = new URLSearchParams(window.location.search);
  const mode = params.get("state");
  const base = createBaseViewState();

  if (mode === "loading") {
    return { ...base, mode: DISPLAY_MODES.loading };
  }
  if (mode === "empty") {
    return {
      ...base,
      mode: DISPLAY_MODES.empty,
      dataConnected: true,
      activeEmployeeCount: 0,
      completedDealCount: 0,
      overallConversionRate: 0,
      stages: FUNNEL_STAGES.map((label) => ({ label, count: 0 })),
    };
  }
  if (mode === "error") {
    return { ...base, mode: DISPLAY_MODES.error };
  }
  if (mode === "connected-zero") {
    return {
      ...base,
      mode: DISPLAY_MODES.ready,
      dataConnected: true,
      activeEmployeeCount: 0,
      completedDealCount: 0,
      overallConversionRate: 0,
      stages: FUNNEL_STAGES.map((label) => ({ label, count: 0 })),
    };
  }

  return { ...base, mode: DISPLAY_MODES.notConnected };
}

function initializeFunnelView() {
  renderFunnelViewState({ ...createBaseViewState(), mode: DISPLAY_MODES.loading });
  const viewState = buildViewStateByQuery();
  state.viewState = viewState;
  renderFunnelViewState(viewState);
}

function getEmploymentStatusMeta(employmentStatus) {
  return (
    EMPLOYMENT_STATUS_META[employmentStatus] || {
      label: employmentStatus || "待確認",
      badgeClass: "is-secondary",
    }
  );
}

function compareEmployeeStatus(left, right) {
  const rankMap = { active: 0, inactive: 1, resigned: 1 };
  const leftRank = rankMap[left] ?? 2;
  const rightRank = rankMap[right] ?? 2;
  return leftRank - rightRank;
}

function sortEmployeesForFunnel(employees) {
  return [...employees].sort((a, b) => {
    const statusCompare = compareEmployeeStatus(
      a?.employmentStatus,
      b?.employmentStatus,
    );
    if (statusCompare !== 0) return statusCompare;
    const leftCode = String(a?.employeeCode || "");
    const rightCode = String(b?.employeeCode || "");
    return leftCode.localeCompare(rightCode, "zh-Hant");
  });
}

function setEmployeeTableState(message, level = "info") {
  const stateElement = document.getElementById("employeeFunnelTableState");
  if (!stateElement) return;
  const hasMessage = Boolean(message);
  stateElement.classList.toggle("is-hidden", !hasMessage);
  stateElement.textContent = message || "";
}

function createTableStatusRow(content) {
  const row = document.createElement("tr");
  row.className = "border-b border-surface-border hover:bg-surface-container-low/30 transition-colors";
  const cell = document.createElement("td");
  cell.colSpan = 7;
  cell.className =
    "py-3 px-4 text-center font-body-sm text-body-sm text-on-surface-variant whitespace-nowrap";
  cell.textContent = content;
  row.appendChild(cell);
  return row;
}

function updateEmployeeFooterCount() {
  const element = document.getElementById("employeeFunnelFooterCount");
  if (!element) return;
  element.textContent = `共 ${state.employees.length} 位業務人員`;
}

function updateSelectedEmployeeRows() {
  const tableBody = document.getElementById("employeeFunnelTableBody");
  if (!tableBody) return;
  const rows = tableBody.querySelectorAll("tr[data-employee-id]");
  rows.forEach((row) => {
    const employeeId = row.dataset.employeeId || "";
    const isSelected =
      state.scope === "employee" && state.selectedEmployeeId === employeeId;
    row.setAttribute("aria-selected", isSelected ? "true" : "false");
    const button = row.querySelector('[data-action="view-funnel"]');
    if (!button) return;
    button.classList.toggle("is-primary", isSelected);
    button.classList.toggle("is-secondary", !isSelected);
    button.textContent = isSelected ? "目前檢視" : "查看漏斗";
  });
}

function renderEmployeeFunnelTable() {
  const tableBody = document.getElementById("employeeFunnelTableBody");
  if (!tableBody) return;

  tableBody.replaceChildren();

  if (state.isEmployeeLoading) {
    setEmployeeTableState("業務資料載入中…", "info");
    tableBody.appendChild(createTableStatusRow("業務資料載入中…"));
    updateEmployeeFooterCount();
    return;
  }

  if (state.employeeLoadError) {
    setEmployeeTableState("業務資料載入失敗，請稍後再試", "error");
    tableBody.appendChild(createTableStatusRow("業務資料載入失敗，請稍後再試"));
    updateEmployeeFooterCount();
    return;
  }

  if (!Array.isArray(state.employees) || state.employees.length === 0) {
    setEmployeeTableState("目前沒有可顯示的業務人員", "info");
    tableBody.appendChild(createTableStatusRow("目前沒有可顯示的業務人員"));
    updateEmployeeFooterCount();
    return;
  }

  const fragment = document.createDocumentFragment();
  state.employees.forEach((employee) => {
    const employeeId = String(employee.employeeId || "");
    const statusMeta = getEmploymentStatusMeta(employee.employmentStatus);
    const isSelected =
      state.scope === "employee" && state.selectedEmployeeId === employeeId;

    const row = document.createElement("tr");
    row.className = "border-b border-surface-border hover:bg-surface-container-low/30 transition-colors";
    row.dataset.employeeId = employeeId;
    row.setAttribute("aria-selected", isSelected ? "true" : "false");
    row.innerHTML = `
      <td class="py-3 px-4 text-on-surface-variant whitespace-nowrap">${employee.employeeCode || "—"}</td>
      <td class="py-3 px-4 font-semibold text-primary whitespace-nowrap">${employee.name || "—"}</td>
      <td class="py-3 px-4 whitespace-nowrap"><span class="erp-badge ${statusMeta.badgeClass}">${statusMeta.label}</span></td>
      <td class="hidden md:table-cell py-3 px-4 whitespace-nowrap">—</td>
      <td class="hidden md:table-cell py-3 px-4 whitespace-nowrap">—</td>
      <td class="hidden md:table-cell py-3 px-4 whitespace-nowrap">—</td>
      <td class="py-3 px-4 text-center">
        <div class="erp-table-actions justify-center">
        <button
          type="button"
          class="erp-btn-sm ${isSelected ? "is-primary" : "is-secondary"}"
          data-action="view-funnel"
          data-employee-id="${employeeId}"
        >
          ${isSelected ? "目前檢視" : "查看漏斗"}
        </button>
        </div>
      </td>
    `;
    fragment.appendChild(row);
  });

  tableBody.appendChild(fragment);
  setEmployeeTableState("", "info");
  updateEmployeeFooterCount();
}

function applyFunnelScopePresentation() {
  if (state.scope === "employee" && state.selectedEmployeeId && state.selectedEmployeeName) {
    setText("funnelScopeTitle", `${state.selectedEmployeeName}－個人銷售漏斗`);
    setText("funnelScopeMeta", `業務編號 ${state.selectedEmployeeId}`);
    setText("funnelAnalysisTitle", "個人漏斗轉換分析");
    return;
  }
  setText("funnelScopeTitle", "全體業務－銷售漏斗");
  setText("funnelScopeMeta", "所有業務人員");
  setText("funnelAnalysisTitle", "全體漏斗轉換分析");
}

function setFunnelScopeAll() {
  state.scope = "all";
  state.selectedEmployeeId = null;
  state.selectedEmployeeName = null;
  applyFunnelScopePresentation();
  updateSelectedEmployeeRows();
}

function setFunnelScopeEmployee(employeeId) {
  const employee = state.employees.find((item) => item.employeeId === employeeId);
  if (!employee) {
    console.error("[personal-sales-funnel] 找不到指定業務", { employeeId });
    return;
  }

  state.scope = "employee";
  state.selectedEmployeeId = employee.employeeId;
  state.selectedEmployeeName = employee.name;
  applyFunnelScopePresentation();
  updateSelectedEmployeeRows();

  const funnelSection = document.getElementById("detailedFunnelSection");
  funnelSection?.scrollIntoView({ behavior: "smooth", block: "start" });
}

function handleEmployeeFunnelTableClick(event) {
  const button = event.target.closest('[data-action="view-funnel"]');
  if (!button) return;
  const { employeeId } = button.dataset;
  if (!employeeId) return;
  setFunnelScopeEmployee(employeeId);
}

function bindEmployeeFunnelEvents() {
  if (employeeTableEventsBound) return;

  const tableBody = document.getElementById("employeeFunnelTableBody");
  if (tableBody) {
    tableBody.addEventListener("click", handleEmployeeFunnelTableClick);
  }

  const viewAllButton = document.getElementById("viewAllFunnelButton");
  if (viewAllButton) {
    viewAllButton.addEventListener("click", () => {
      setFunnelScopeAll();
      const funnelSection = document.getElementById("detailedFunnelSection");
      funnelSection?.scrollIntoView({ behavior: "smooth", block: "start" });
    });
  }

  employeeTableEventsBound = true;
}

async function loadEmployees() {
  state.isEmployeeLoading = true;
  state.employeeLoadError = null;
  renderEmployeeFunnelTable();

  try {
    const employees = await getEmployees();
    state.employees = sortEmployeesForFunnel(Array.isArray(employees) ? employees : []);
  } catch (error) {
    state.employeeLoadError = error;
    state.employees = [];
    throw error;
  } finally {
    state.isEmployeeLoading = false;
  }
}

function showEmployeeTableError() {
  setEmployeeTableState("業務資料載入失敗，請稍後再試", "error");
  renderEmployeeFunnelTable();
}

document.addEventListener("DOMContentLoaded", async () => {
  try {
    initializeFunnelView();
    bindEmployeeFunnelEvents();

    await loadEmployees();
    renderEmployeeFunnelTable();

    setFunnelScopeAll();
  } catch (error) {
    console.error("[personal-sales-funnel] 初始化失敗", error);
    showEmployeeTableError();
    setFunnelScopeAll();
  }
});
