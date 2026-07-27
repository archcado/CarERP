import { getSalespersons, getSalesOpportunities, getCustomerAssignments } from "../../assets/js/services/sales-data-service.js";
import {
  buildOverallFunnelSummary,
  buildSalespersonFunnelSummary,
  buildSalespersonFunnelRows,
  STAGE_LABELS,
} from "../../assets/js/services/sales-funnel-service.js";
import {
  buildSalesDateRangeFromInclusiveDates,
  getSalesRangeFromUrl,
  setSalesRangeInUrl,
} from "../../assets/js/utils/sales-period.js";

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
  salespersons: [],
  opportunities: [],
  assignments: [],
  scope: "all",
  selectedSalespersonId: null,
  selectedSalespersonName: null,
  isSalespersonLoading: false,
  salespersonLoadError: null,
  dataConnected: false,
  isDataLoading: false,
  dataLoadError: null,
  viewState: null,
  analysisPeriod: getSalesRangeFromUrl(),
};

let salespersonTableEventsBound = false;
let funnelVisibilityRefreshBound = false;
let funnelRefreshInProgress = false;
let lastFunnelRefreshAt = 0;
const FUNNEL_REFRESH_DEBOUNCE_MS = 800;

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
    cohortCount: null,
    cohortWonCount: null,
    largestDropStage: null,
    totalLostCount: null,
    lostStageCounts: [],
    topLostStages: [],
    stageDropOffs: [],
    largestStageDropOff: null,
    topStageDropOffs: [],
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

  const titleElement = element
    .closest(".funnel-kpi-card")
    ?.querySelector(".erp-kpi-title");
  if (titleElement) {
    titleElement.textContent = "最大落差區間";
  }

  const topStageDropOffs = Array.isArray(viewState.topStageDropOffs)
    ? viewState.topStageDropOffs
    : [];
  const largestStageDropOff = viewState.largestStageDropOff;
  if (!largestStageDropOff) {
    element.className =
      "funnel-kpi-stage funnel-kpi-text-value funnel-kpi-stage--pending";
    element.textContent = "尚無階段落差";
    return;
  }

  element.className = "funnel-kpi-stage funnel-kpi-text-value";
  if (topStageDropOffs.length > 1) {
    element.innerHTML = `
      <span class="funnel-kpi-stage__label">${topStageDropOffs.length} 個區間並列</span>
      <span class="funnel-kpi-stage__count">各 ${largestStageDropOff.dropCount} 件</span>
    `;
    return;
  }

  element.innerHTML = `
    <span class="funnel-kpi-stage__label">${largestStageDropOff.fromLabel}－${largestStageDropOff.toLabel}</span>
    <span class="funnel-kpi-stage__count">${largestStageDropOff.dropCount} 件</span>
  `;
}

function renderFunnelStages(viewState) {
  viewState.stages.slice(0, 6).forEach((stage, index) => {
    const stageIndex = index + 1;
    setText(`funnelStageLabel${stageIndex}`, stage.label);
    setText(`funnelStageCount${stageIndex}`, formatKpiValue(stage.count));
  });
}

function createCalculationText(label, value) {
  const wrapper = document.createElement("div");
  wrapper.className = "space-y-1";

  const labelElement = document.createElement("p");
  labelElement.className =
    "font-label-md text-label-md text-on-surface-variant";
  labelElement.textContent = label;

  const valueElement = document.createElement("p");
  valueElement.className = "font-body-sm text-body-sm text-on-surface";
  valueElement.textContent = value;

  wrapper.append(labelElement, valueElement);
  return wrapper;
}

function createStageDropOffCalculation(stageDropOffs) {
  const wrapper = document.createElement("div");
  wrapper.className = "space-y-1";

  const labelElement = document.createElement("p");
  labelElement.className =
    "font-label-md text-label-md text-on-surface-variant";
  labelElement.textContent = "階段落差分布";
  wrapper.appendChild(labelElement);

  if (stageDropOffs.length === 0) {
    const emptyElement = document.createElement("p");
    emptyElement.className = "font-body-sm text-body-sm text-on-surface";
    emptyElement.textContent = "各相鄰階段目前沒有數量落差";
    wrapper.appendChild(emptyElement);
    return wrapper;
  }

  stageDropOffs.forEach((dropOff) => {
    const valueElement = document.createElement("p");
    valueElement.className = "font-body-sm text-body-sm text-on-surface";
    valueElement.textContent =
      `${dropOff.fromLabel}－${dropOff.toLabel}：` +
      `${dropOff.fromCount} − ${dropOff.toCount} = ${dropOff.dropCount} 件`;
    wrapper.appendChild(valueElement);
  });

  return wrapper;
}

function renderConversionCalculation(viewState) {
  const element = document.getElementById("conversionAnalysisList");
  if (!element) return;

  element.replaceChildren();

  if (viewState.mode !== DISPLAY_MODES.ready) {
    element.classList.add("is-hidden");
    return;
  }

  const title = document.createElement("p");
  title.className = "font-label-md text-label-md text-on-surface mb-3";
  title.textContent = "實際計算過程";

  const content = document.createElement("div");
  content.className = "space-y-3";

  const cohortCount = Number(viewState.cohortCount) || 0;
  const cohortWonCount = Number(viewState.cohortWonCount) || 0;
  const conversionText =
    cohortCount > 0
      ? `同期成交 ${cohortWonCount} 件 ÷ 有效商機 ${cohortCount} 件 = ${formatPercentValue(
          viewState.overallConversionRate,
        )}`
      : "本期沒有可計算的有效商機";

  const stageDropOffs = Array.isArray(viewState.stageDropOffs)
    ? viewState.stageDropOffs
    : [];

  content.append(
    createCalculationText("同期商機成交率", conversionText),
    createStageDropOffCalculation(stageDropOffs),
  );

  element.append(title, content);
  element.classList.remove("is-hidden");
}

function renderAnalysisPanel(viewState) {
  setText(
    "overallConversionRate",
    formatPercentValue(viewState.overallConversionRate),
  );
  const topStageDropOffs = Array.isArray(viewState.topStageDropOffs)
    ? viewState.topStageDropOffs
    : [];
  const largestDropText =
    topStageDropOffs.length > 1
      ? `${topStageDropOffs.length} 個區間並列`
      : viewState.largestStageDropOff
        ? `${viewState.largestStageDropOff.fromLabel}－${viewState.largestStageDropOff.toLabel}`
        : "尚無階段落差";
  const largestDropValue = document.getElementById("largestDropStage");
  const largestDropLabel = largestDropValue?.previousElementSibling;
  if (largestDropLabel) {
    largestDropLabel.textContent = "最大落差區間";
  }
  setText("largestDropStage", largestDropText);
  renderConversionCalculation(viewState);
}

function renderKpis(viewState) {
  setText("funnelSalespersonCount", formatKpiValue(viewState.activeEmployeeCount));
  setText("funnelMonthlyWonCount", formatKpiValue(viewState.completedDealCount));
  setText("funnelDealConversionRate", formatKpiValue(viewState.overallConversionRate));
  renderLargestDropKpi(viewState);
}

function renderFunnelViewState(viewState) {
  state.dataConnected = Boolean(viewState.dataConnected);
  const statsText =
    state.dataConnected && viewState.mode === DISPLAY_MODES.ready
      ? `${state.analysisPeriod.label} 建立之有效商機各階段累積到達數`
      : "尚未接入銷售階段歷程資料";
  setText("funnelStatsScope", statsText);
  renderStateMessage(viewState);
  renderKpis(viewState);
  renderFunnelStages(viewState);
  renderAnalysisPanel(viewState);
  setText("funnelWonPeriodMeta", `${state.analysisPeriod.label} 成交商機`);
  setText("funnelCohortPeriodMeta", `${state.analysisPeriod.label} 建立商機`);
  setText("funnelLostPeriodMeta", `${state.analysisPeriod.label} 商機流失統計`);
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
      cohortCount: 0,
      cohortWonCount: 0,
      totalLostCount: 0,
      lostStageCounts: [],
      topLostStages: [],
      stageDropOffs: [],
      largestStageDropOff: null,
      topStageDropOffs: [],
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
      cohortCount: 0,
      cohortWonCount: 0,
      totalLostCount: 0,
      lostStageCounts: [],
      topLostStages: [],
      stageDropOffs: [],
      largestStageDropOff: null,
      topStageDropOffs: [],
      stages: FUNNEL_STAGES.map((label) => ({ label, count: 0 })),
    };
  }

  return { ...base, mode: DISPLAY_MODES.notConnected };
}

function initializeFunnelView() {
  renderFunnelViewState({ ...createBaseViewState(), mode: DISPLAY_MODES.loading });
}

function loadFunnelViewState(scope) {
  try {
    let summary;

    if (scope === "all") {
      summary = buildOverallFunnelSummary(
        state.opportunities,
        state.salespersons,
        state.analysisPeriod,
      );
    } else if (scope === "salesperson" && state.selectedSalespersonId) {
      summary = buildSalespersonFunnelSummary(
        state.selectedSalespersonId,
        state.opportunities,
        state.salespersons,
        state.analysisPeriod,
      );
    } else {
      summary = buildOverallFunnelSummary(
        state.opportunities,
        state.salespersons,
        state.analysisPeriod,
      );
    }

    // 轉換為 flatViewState 格式
    const flatViewState = {
      mode: DISPLAY_MODES.ready,
      dataConnected: true,
      activeEmployeeCount: summary.activeEmployeeCount,
      completedDealCount: summary.completedDealCount,
      overallConversionRate: summary.overallConversionRate,
      cohortCount: summary.cohortCount,
      cohortWonCount: summary.cohortWonCount,
      largestDropStage: summary.largestDropStage,
      totalLostCount: summary.totalLostCount,
      lostStageCounts: summary.lostStageCounts,
      topLostStages: summary.topLostStages,
      stageDropOffs: summary.stageDropOffs,
      largestStageDropOff: summary.largestStageDropOff,
      topStageDropOffs: summary.topStageDropOffs,
      stages: Object.keys(summary.stageCounts).map((stageCode) => {
        const stageLabelOrder = [
          "已分配客戶",
          "需求已確認",
          "已到店體驗",
          "報價已送出",
          "合約已簽署",
          "交易已完成",
        ];
        const codeToLabel = {
          assignedCustomer: stageLabelOrder[0],
          requirementConfirmed: stageLabelOrder[1],
          storeExperienceCompleted: stageLabelOrder[2],
          quotationSent: stageLabelOrder[3],
          contractSigned: stageLabelOrder[4],
          dealCompleted: stageLabelOrder[5],
        };
        return {
          label: codeToLabel[stageCode] || stageCode,
          count: summary.stageCounts[stageCode],
        };
      }),
    };

    state.viewState = flatViewState;
    renderFunnelViewState(flatViewState);
    updateSalespersonFooterCount();
  } catch (error) {
    console.error("[personal-sales-funnel] 計算漏斗狀態失敗", error);
    const errorViewState = {
      ...createBaseViewState(),
      mode: DISPLAY_MODES.error,
    };
    state.viewState = errorViewState;
    renderFunnelViewState(errorViewState);
  }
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

function sortSalespersonsForFunnel(salespersons) {
  return [...salespersons].sort((a, b) => {
    const statusCompare = compareEmployeeStatus(
      a?.employmentStatus,
      b?.employmentStatus,
    );
    if (statusCompare !== 0) return statusCompare;
    const leftCode = String(a?.salespersonCode || "");
    const rightCode = String(b?.salespersonCode || "");
    return leftCode.localeCompare(rightCode, "zh-Hant");
  });
}

function setSalespersonTableState(message, level = "info") {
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
  cell.colSpan = 6;
  cell.className =
    "py-3 px-4 text-center font-body-sm text-body-sm text-on-surface-variant whitespace-nowrap";
  cell.textContent = content;
  row.appendChild(cell);
  return row;
}

function updateSalespersonFooterCount() {
  const element = document.getElementById("employeeFunnelFooterCount");
  if (!element) return;
  element.textContent = `共 ${state.salespersons.length} 位業務人員`;
}

function updateSelectedSalespersonRows() {
  const tableBody = document.getElementById("employeeFunnelTableBody");
  if (!tableBody) return;
  const rows = tableBody.querySelectorAll("tr[data-salesperson-id]");
  rows.forEach((row) => {
    const salespersonId = row.dataset.salespersonId || "";
    const isSelected =
      state.scope === "salesperson" && state.selectedSalespersonId === salespersonId;
    row.setAttribute("aria-selected", isSelected ? "true" : "false");
    const button = row.querySelector('[data-action="view-funnel"]');
    if (!button) return;
    button.classList.toggle("is-primary", isSelected);
    button.classList.toggle("is-secondary", !isSelected);
    button.textContent = isSelected ? "目前檢視" : "查看漏斗";
  });
}

function renderSalespersonFunnelTable() {
  const tableBody = document.getElementById("employeeFunnelTableBody");
  if (!tableBody) return;

  tableBody.replaceChildren();

  if (state.isDataLoading || state.isSalespersonLoading) {
    setSalespersonTableState("資料載入中…", "info");
    tableBody.appendChild(createTableStatusRow("資料載入中…"));
    updateSalespersonFooterCount();
    return;
  }

  if (state.dataLoadError || state.salespersonLoadError) {
    setSalespersonTableState("資料載入失敗，請稍後再試", "error");
    tableBody.appendChild(createTableStatusRow("資料載入失敗，請稍後再試"));
    updateSalespersonFooterCount();
    return;
  }

  if (!Array.isArray(state.salespersons) || state.salespersons.length === 0) {
    setSalespersonTableState("目前沒有可顯示的業務人員", "info");
    tableBody.appendChild(createTableStatusRow("目前沒有可顯示的業務人員"));
    updateSalespersonFooterCount();
    return;
  }

  // 使用新服務計算表格行資料
  const tableRows = buildSalespersonFunnelRows(
    state.opportunities,
    state.salespersons,
    state.assignments,
    state.analysisPeriod,
  );

  const fragment = document.createDocumentFragment();
  tableRows.forEach((row) => {
    const salespersonId = String(row.salespersonId || "");
    const isSelected =
      state.scope === "salesperson" && state.selectedSalespersonId === salespersonId;

    const conversionRateDisplay =
      row.conversionRate !== null ? `${row.conversionRate.toFixed(1)}%` : "—";

    const tr = document.createElement("tr");
    tr.className = "border-b border-surface-border hover:bg-surface-container-low/30 transition-colors";
    tr.dataset.salespersonId = salespersonId;
    tr.setAttribute("aria-selected", isSelected ? "true" : "false");
    tr.innerHTML = `
      <td class="py-3 px-4 text-on-surface-variant whitespace-nowrap">${row.salespersonCode || "—"}</td>
      <td class="py-3 px-4 font-semibold text-primary whitespace-nowrap">${row.salespersonName || "—"}</td>
      <td class="hidden md:table-cell py-3 px-4 whitespace-nowrap">${row.assignedCustomerCount}</td>
      <td class="hidden md:table-cell py-3 px-4 whitespace-nowrap">${row.completedDealCount}</td>
      <td class="hidden md:table-cell py-3 px-4 whitespace-nowrap">${conversionRateDisplay}</td>
      <td class="py-3 px-4 text-center">
        <div class="erp-table-actions justify-center">
        <button
          type="button"
          class="erp-btn-sm ${isSelected ? "is-primary" : "is-secondary"}"
          data-action="view-funnel"
          data-salesperson-id="${salespersonId}"
        >
          ${isSelected ? "目前檢視" : "查看漏斗"}
        </button>
        </div>
      </td>
    `;
    fragment.appendChild(tr);
  });

  tableBody.appendChild(fragment);
  setSalespersonTableState("", "info");
  updateSalespersonFooterCount();
}

function applyFunnelScopePresentation() {
  if (state.scope === "salesperson" && state.selectedSalespersonId && state.selectedSalespersonName) {
    setText("funnelScopeTitle", `${state.selectedSalespersonName}－個人銷售漏斗`);
    setText("funnelScopeMeta", `業務編號 ${state.selectedSalespersonId}`);
    setText("funnelAnalysisTitle", "個人漏斗轉換分析");
    return;
  }
  setText("funnelScopeTitle", "全體業務－銷售漏斗");
  setText("funnelScopeMeta", "所有業務人員");
  setText("funnelAnalysisTitle", "全體漏斗轉換分析");
}

function setFunnelScopeAll() {
  state.scope = "all";
  state.selectedSalespersonId = null;
  state.selectedSalespersonName = null;
  applyFunnelScopePresentation();
  updateSelectedSalespersonRows();
  loadFunnelViewState("all");
}

function setFunnelScopeSalesperson(salespersonId) {
  const salesperson = state.salespersons.find((item) => item.salespersonId === salespersonId);
  if (!salesperson) {
    console.error("[personal-sales-funnel] 找不到指定業務", { salespersonId });
    return;
  }

  state.scope = "salesperson";
  state.selectedSalespersonId = String(salesperson.salespersonId);
  state.selectedSalespersonName = salesperson.name;
  applyFunnelScopePresentation();
  updateSelectedSalespersonRows();
  loadFunnelViewState("salesperson");

  const funnelSection = document.getElementById("detailedFunnelSection");
  funnelSection?.scrollIntoView({ behavior: "smooth", block: "start" });
}

function handleSalespersonFunnelTableClick(event) {
  const button = event.target.closest('[data-action="view-funnel"]');
  if (!button) return;
  const { salespersonId } = button.dataset;
  if (!salespersonId) return;
  setFunnelScopeSalesperson(salespersonId);
}

function bindSalespersonFunnelEvents() {
  if (salespersonTableEventsBound) return;

  const tableBody = document.getElementById("employeeFunnelTableBody");
  if (tableBody) {
    tableBody.addEventListener("click", handleSalespersonFunnelTableClick);
  }

  const viewAllButton = document.getElementById("viewAllFunnelButton");
  if (viewAllButton) {
    viewAllButton.addEventListener("click", () => {
      setFunnelScopeAll();
      const funnelSection = document.getElementById("detailedFunnelSection");
      funnelSection?.scrollIntoView({ behavior: "smooth", block: "start" });
    });
  }

  const fromInput = document.getElementById("funnelRangeFromInput");
  const toInput = document.getElementById("funnelRangeToInput");
  if (fromInput) fromInput.value = state.analysisPeriod.from;
  if (toInput) toInput.value = state.analysisPeriod.inclusiveTo;
  document.getElementById("applyFunnelRangeButton")?.addEventListener("click", async () => {
    try {
      const range = buildSalesDateRangeFromInclusiveDates(
        fromInput?.value,
        toInput?.value,
      );
      state.analysisPeriod = setSalesRangeInUrl(range, { replace: false });
      setText("funnelRangeStatus", "正在載入所選期間商機……");
      await loadFunnelData();
      loadFunnelViewState(state.scope);
      renderSalespersonFunnelTable();
      setText("funnelRangeStatus", `${state.analysisPeriod.label} 統計已更新`);
    } catch (error) {
      setText("funnelRangeStatus", error.message || "日期區間無效");
    }
  });
  window.addEventListener("popstate", () => {
    const range = getSalesRangeFromUrl();
    if (range.from === state.analysisPeriod.from && range.to === state.analysisPeriod.to) return;
    state.analysisPeriod = range;
    if (fromInput) fromInput.value = range.from;
    if (toInput) toInput.value = range.inclusiveTo;
    loadFunnelData().then(() => {
      loadFunnelViewState(state.scope);
      renderSalespersonFunnelTable();
    }).catch(showDataLoadError);
  });

  salespersonTableEventsBound = true;
}

async function loadSalespersons() {
  state.isSalespersonLoading = true;
  state.salespersonLoadError = null;
  renderSalespersonFunnelTable();

  try {
    const currentUser = window.CurrentUser?.getCurrentUser();
    let salespersons;
    if (currentUser?.role === "SALES") {
      const response = await fetch("/api/sales/me", {
        headers: { Accept: "application/json" },
      });
      if (!response.ok) throw new Error("無法取得登入業務資料");
      const profile = await response.json();
      salespersons = [{
        salespersonId: profile.salespersonId,
        employeeId: profile.employeeId,
        name: profile.employeeName,
        employmentStatus: profile.employmentStatus,
        maxActiveOpportunities: profile.maxActiveOpportunities,
        acceptingAssignments: profile.acceptingAssignments,
      }];
    } else {
      salespersons = await getSalespersons();
    }
    state.salespersons = sortSalespersonsForFunnel(Array.isArray(salespersons) ? salespersons : []);
  } catch (error) {
    state.salespersonLoadError = error;
    state.salespersons = [];
    throw error;
  } finally {
    state.isSalespersonLoading = false;
  }
}

async function loadFunnelData() {
  state.isDataLoading = true;
  state.dataLoadError = null;

  try {
    const [opportunities, assignments] = await Promise.all([
      getSalesOpportunities({
        from: state.analysisPeriod.from,
        to: state.analysisPeriod.to,
      }),
      getCustomerAssignments(),
    ]);

    state.opportunities = Array.isArray(opportunities) ? opportunities : [];
    state.assignments = Array.isArray(assignments) ? assignments : [];
    state.dataConnected = true;
  } catch (error) {
    state.dataLoadError = error;
    state.opportunities = [];
    state.assignments = [];
    state.dataConnected = false;
    throw error;
  } finally {
    state.isDataLoading = false;
  }
}

function renderCurrentFunnelScope() {
  renderSalespersonFunnelTable();
  applyFunnelScopePresentation();
  updateSelectedSalespersonRows();
  loadFunnelViewState(state.scope);
}

async function refreshFunnelWhenVisible() {
  if (document.visibilityState !== "visible") return;
  if (state.isDataLoading || funnelRefreshInProgress) return;

  const now = Date.now();
  if (now - lastFunnelRefreshAt < FUNNEL_REFRESH_DEBOUNCE_MS) return;

  funnelRefreshInProgress = true;
  try {
    await loadFunnelData();
    renderCurrentFunnelScope();
    lastFunnelRefreshAt = Date.now();
  } catch (error) {
    console.error("[personal-sales-funnel] 重新整理失敗", error);
    showDataLoadError();
  } finally {
    funnelRefreshInProgress = false;
  }
}

function bindFunnelVisibilityRefresh() {
  if (funnelVisibilityRefreshBound) return;

  window.addEventListener("focus", () => {
    void refreshFunnelWhenVisible();
  });

  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState === "visible") {
      void refreshFunnelWhenVisible();
    }
  });

  funnelVisibilityRefreshBound = true;
}

function showDataLoadError() {
  const errorViewState = {
    ...createBaseViewState(),
    mode: DISPLAY_MODES.error,
  };
  state.viewState = errorViewState;
  renderFunnelViewState(errorViewState);
  renderSalespersonFunnelTable();
}

document.addEventListener("DOMContentLoaded", async () => {
  try {
    state.analysisPeriod = setSalesRangeInUrl(state.analysisPeriod);
    initializeFunnelView();
    bindSalespersonFunnelEvents();
    bindFunnelVisibilityRefresh();

    // 平行載入員工和商機資料
    await Promise.all([loadSalespersons(), loadFunnelData()]);
    lastFunnelRefreshAt = Date.now();

    // 呈現員工表格
    renderSalespersonFunnelTable();

    const currentUser = window.CurrentUser?.getCurrentUser();
    if (currentUser?.role === "SALES" && state.salespersons[0]) {
      document.getElementById("viewAllFunnelButton")?.classList.add("is-hidden");
      setFunnelScopeSalesperson(state.salespersons[0].salespersonId);
    } else {
      setFunnelScopeAll();
    }
  } catch (error) {
    console.error("[personal-sales-funnel] 初始化失敗", error);
    showDataLoadError();
    setFunnelScopeAll();
  }
});
