import {
  getSalesDictionaries,
  getSalesActivities,
  selectPrimaryOpportunity,
} from "../../assets/js/services/sales-data-service.js";
import {
  buildSalesDateRangeFromInclusiveDates,
  getCalendarAnchorForRange,
  getCalendarStateFromUrl,
  getSalesRangeFromUrl,
  setCalendarStateInUrl,
  setSalesRangeInUrl,
} from "../../assets/js/utils/sales-period.js";

const ROUTES = Object.freeze({
  salesCenter: "./sales-center.html",
  customerManagement: "../customer-management/customer-management.html",
});

const FOLLOW_UP_STATUS_DEFINITIONS = Object.freeze({
  unplanned: Object.freeze({ label: "尚未安排", badgeClass: "is-unplanned" }),
  scheduled: Object.freeze({ label: "已安排", badgeClass: "is-scheduled" }),
  today: Object.freeze({ label: "今日追蹤", badgeClass: "is-today" }),
  overdue: Object.freeze({ label: "逾期追蹤", badgeClass: "is-overdue" }),
});

const FOLLOW_UP_FILTER_CODE_SET = new Set(
  Object.keys(FOLLOW_UP_STATUS_DEFINITIONS),
);

const KPI_FILTER_DEFINITIONS = Object.freeze({
  today: Object.freeze({ label: "今日待聯絡" }),
  overdue: Object.freeze({ label: "逾期追蹤" }),
  unplanned: Object.freeze({ label: "尚未安排追蹤" }),
  completedThisWeek: Object.freeze({ label: "本週已完成" }),
});

const KPI_FILTER_CODE_SET = new Set(Object.keys(KPI_FILTER_DEFINITIONS));

const CALENDAR_LIST_FILTER_DEFINITIONS = Object.freeze({
  pending: Object.freeze({ label: "待處理" }),
  today: Object.freeze({ label: "今日待聯絡" }),
  overdue: Object.freeze({ label: "逾期追蹤" }),
  unplanned: Object.freeze({ label: "尚未安排" }),
  completedThisWeek: Object.freeze({ label: "本週已完成" }),
  monthAll: Object.freeze({ label: "本月全部" }),
  rangeAll: Object.freeze({ label: "分析期間全部" }),
});

const CALENDAR_LIST_FILTER_CODE_SET = new Set(
  Object.keys(CALENDAR_LIST_FILTER_DEFINITIONS),
);

const CALENDAR_VIEW_CODE_SET = new Set(["month", "week", "list"]);

const CALENDAR_STATUS_DEFINITIONS = Object.freeze({
  scheduled: Object.freeze({ label: "已安排" }),
  today: Object.freeze({ label: "今日追蹤" }),
  overdue: Object.freeze({ label: "逾期追蹤" }),
  completed: Object.freeze({ label: "已完成" }),
  cancelled: Object.freeze({ label: "已取消" }),
  unplanned: Object.freeze({ label: "尚未安排" }),
});

const SALES_STAGE_DEFINITIONS = Object.freeze([
  Object.freeze({ code: "assignedCustomer", label: "已分配客戶", order: 1 }),
  Object.freeze({
    code: "requirementConfirmed",
    label: "需求已確認",
    order: 2,
  }),
  Object.freeze({
    code: "storeExperienceCompleted",
    label: "已到店體驗",
    order: 3,
  }),
  Object.freeze({ code: "quotationSent", label: "報價已送出", order: 4 }),
  Object.freeze({ code: "contractSigned", label: "合約已簽署", order: 5 }),
  Object.freeze({ code: "dealCompleted", label: "交易已完成", order: 6 }),
]);

const SALES_STAGE_CODE_SET = new Set(
  SALES_STAGE_DEFINITIONS.map((stage) => stage.code),
);

const WORKBENCH_STAGE_FILTER_DEFINITIONS = Object.freeze([
  ...SALES_STAGE_DEFINITIONS.slice(0, 4),
  Object.freeze({
    code: "contractProcess",
    label: "進入合約程序",
    order: 5,
  }),
]);

const WORKBENCH_STAGE_FILTER_CODE_SET = new Set(
  WORKBENCH_STAGE_FILTER_DEFINITIONS.map((stage) => stage.code),
);

const CONTRACT_PROCESS_STAGE_CODE_SET = new Set([
  "contractSigned",
  "dealCompleted",
]);

const SALESPERSON_NEXT_STAGE_CODE_MAP = Object.freeze({
  assignedCustomer: "requirementConfirmed",
  requirementConfirmed: "storeExperienceCompleted",
  storeExperienceCompleted: "quotationSent",
});

const PAGE_MESSAGE_CLASS =
  "mb-4 rounded-lg border border-surface-border bg-surface-elevated px-4 py-3 font-body-sm text-body-sm text-on-surface-variant";
const PAGE_MESSAGE_HIDDEN_CLASS = "hidden";

const state = {
  salespersonId: null,
  salesperson: null,
  assignedCustomers: [],
  opportunities: [],
  activities: [],
  localActivities: [],
  followUps: [],
  customers: [],
  filteredCustomers: [],
  searchInputValue: "",
  searchKeyword: "",
  stage: "",
  followUpStatus: "",
  kpiFilter: "",
  currentPage: 1,
  rowsPerPage: 5,
  activeCustomerId: null,
  activeFollowUpId: null,
  activeCalendarFollowUpId: null,
  followUpFormSnapshot: "",
  calendarView: "month",
  calendarListFilter: "pending",
  calendarAnchorDate: new Date(),
  hasValidSalesperson: false,
  stageLabelMap: new Map(),
  sourceLabelMap: new Map(),
  opportunityStatusLabelMap: new Map(),
  activityTypeLabelMap: new Map(),
  stageOrderMap: new Map(),
  isLoading: false,
  loadError: null,
  isSavingFollowUp: false,
  isSavingStage: false,
  pendingStageAdvance: null,
  isLinkingOrder: false,
  range: getSalesRangeFromUrl(),
  activityItems: [],
  activityPage: 0,
  activityPageSize: 10,
  activityTotalElements: 0,
  activityTotalPages: 0,
  isActivityLoading: false,
  activityLoadError: null,
};

let workspaceConfirmationResolve = null;

function closeWorkspaceConfirmation(confirmed = false) {
  const modal = document.getElementById("workspaceConfirmModal");
  if (!modal?.classList.contains("is-open")) return;

  modal.classList.remove("is-open");
  modal.setAttribute("aria-hidden", "true");
  syncBodyModalState();

  const resolve = workspaceConfirmationResolve;
  workspaceConfirmationResolve = null;
  resolve?.(confirmed);
}

function requestWorkspaceConfirmation({
  title = "確認操作",
  message,
  confirmLabel = "確認",
} = {}) {
  if (workspaceConfirmationResolve) {
    return Promise.resolve(false);
  }

  setText("workspaceConfirmTitle", title);
  setText("workspaceConfirmMessage", message || "確定要執行這項操作嗎？");
  setText("workspaceConfirmSubmitButton", confirmLabel);

  const modal = document.getElementById("workspaceConfirmModal");
  modal.classList.add("is-open");
  modal.setAttribute("aria-hidden", "false");
  syncBodyModalState();

  window.setTimeout(() => {
    document.getElementById("workspaceConfirmSubmitButton")?.focus();
  }, 0);

  return new Promise((resolve) => {
    workspaceConfirmationResolve = resolve;
  });
}

async function requestJson(url, options = {}) {
  const response = await fetch(url, {
    cache: "no-store",
    ...options,
    headers: {
      Accept: "application/json",
      ...(options.body
        ? { "Content-Type": "application/json; charset=utf-8" }
        : {}),
      ...(options.headers || {}),
    },
  });

  let payload = null;
  if (response.status !== 204) {
    const text = await response.text();
    if (text) {
      try {
        payload = JSON.parse(text);
      } catch {
        payload = text;
      }
    }
  }

  if (!response.ok) {
    const message =
      typeof payload === "string"
        ? payload
        : payload?.message || `HTTP ${response.status}`;
    const error = new Error(message);
    error.status = response.status;
    error.payload = payload;
    throw error;
  }

  return payload;
}

function getSalespersonApiBase(salespersonId = state.salespersonId) {
  return `/api/sales/salespersons/${encodeURIComponent(salespersonId || "")}`;
}

function getApiErrorMessage(error, fallback) {
  if (error?.status === 409) {
    return error.message || "資料狀態已變更，請重新整理後再試。";
  }

  if (error?.status === 404) {
    return error.message || "找不到指定資料。";
  }

  if (error?.status === 400) {
    return error.message || "輸入資料不正確。";
  }

  return fallback;
}

function showCustomerToast(message, type = "info", options = {}) {
  const region = document.getElementById("customerToastRegion");
  if (!region) return;
  const definitions = {
    success: { title: "操作成功", icon: "check_circle", duration: 3200 },
    error: { title: "操作失敗", icon: "error", duration: 5200 },
    warning: { title: "請注意", icon: "warning", duration: 4200 },
    info: { title: "系統提示", icon: "info", duration: 3600 },
  };
  const config = definitions[type] || definitions.info;
  const toast = document.createElement("div");
  toast.className = `customer-toast is-${type}`;
  toast.setAttribute("role", type === "error" ? "alert" : "status");
  const icon = document.createElement("span");
  icon.className = "material-symbols-outlined customer-toast-icon";
  icon.setAttribute("aria-hidden", "true");
  icon.textContent = config.icon;
  const content = document.createElement("div");
  const title = document.createElement("p");
  title.className = "customer-toast-title";
  title.textContent = options.title || config.title;
  const detail = document.createElement("p");
  detail.className = "customer-toast-message";
  detail.textContent = String(message || "請稍後再試。");
  content.append(title, detail);
  const closeButton = document.createElement("button");
  closeButton.type = "button";
  closeButton.className = "customer-toast-close";
  closeButton.setAttribute("aria-label", "關閉通知");
  closeButton.innerHTML =
    '<span class="material-symbols-outlined" aria-hidden="true">close</span>';
  let timerId;
  const removeToast = () => {
    window.clearTimeout(timerId);
    toast.classList.add("is-leaving");
    window.setTimeout(() => toast.remove(), 170);
  };
  closeButton.addEventListener("click", removeToast);
  toast.append(icon, content, closeButton);
  region.appendChild(toast);
  timerId = window.setTimeout(removeToast, options.duration || config.duration);
}

function normalizeSalespersonDetail(item) {
  if (!item || typeof item !== "object") {
    return null;
  }

  return {
    salespersonId: String(item.salespersonId ?? "").trim().toUpperCase(),
    employeeId: String(item.employeeId ?? "").trim().toUpperCase(),
    name: item.employeeName ?? "",
    email: item.employeeEmail ?? "",
    phone: item.employeePhone ?? "",
    positionName: item.positionName ?? "",
    employmentStatus: String(item.employmentStatus ?? "").trim().toUpperCase(),
    maxActiveOpportunities: item.maxActiveOpportunities ?? null,
    acceptingAssignments: item.acceptingAssignments ?? null,
    note: item.note ?? "",
  };
}

function applyCustomerWorkspacePayload(items) {
  const customersById = new Map();
  const opportunitiesById = new Map();
  const activitiesByCustomerId = new Map();

  items.forEach((item) => {
    if (!item?.customerId) return;

    customersById.set(item.customerId, {
      customerId: item.customerId,
      name: item.name || "",
      phone: item.phone || "",
      email: item.email || "",
      customerSource: item.customerSource || "",
      customerStatus: item.customerStatus || "",
      createdAt: item.createdAt || null,
      updatedAt: item.updatedAt || null,
      budgetMin: item.budgetMin,
      budgetMax: item.budgetMax,
      preferredBrand: item.preferredBrand || "",
      preferredModel: item.preferredModel || "",
      note: item.note || "",
    });

    if (item.opportunityId) {
      opportunitiesById.set(item.opportunityId, {
        opportunityId: item.opportunityId,
        customerId: item.customerId,
        ownerSalespersonId: item.salespersonId || null,
        stage: item.stage || null,
        status: item.opportunityStatus || null,
        expectedAmount: item.expectedAmount,
        quotedAmount: item.quotedAmount,
      });
    }

    if (item.lastContactAt) {
      activitiesByCustomerId.set(item.customerId, {
        activityId: `LATEST-${item.customerId}`,
        customerId: item.customerId,
        salespersonId: item.salespersonId || null,
        employeeId: item.employeeId || null,
        opportunityId: item.opportunityId || null,
        activityType: item.latestActivityType || null,
        activityAt: item.lastContactAt,
        summary: item.latestActivitySummary || "",
        result: item.latestActivityResult || null,
      });
    }
  });

  state.assignedCustomers = [...customersById.values()];
  state.opportunities = [...opportunitiesById.values()];
  state.activities = [...activitiesByCustomerId.values()];
}

function normalizeFollowUps(items) {
  return items.map((item) => ({
    followUpId: item.followUpId,
    customerId: item.customerId,
    opportunityId: item.opportunityId,
    salespersonId: item.salespersonId,
    scheduledAt: item.scheduledAt,
    followUpType: item.followUpType,
    purpose: item.purpose,
    priority: item.priority,
    status: item.status,
    completedAt: item.completedAt,
    cancelledAt: item.cancelledAt,
    result: item.result,
    completionSummary: item.completionSummary,
    note: item.note,
    createdAt: item.createdAt,
    updatedAt: item.updatedAt,
  }));
}

async function loadCustomerFollowUps(salespersonId) {
  const payload = await requestJson(
    `${getSalespersonApiBase(salespersonId)}/follow-ups`,
  );

  return Array.isArray(payload?.customerFollowUps)
    ? normalizeFollowUps(payload.customerFollowUps)
    : [];
}

function setText(id, value) {
  const element = document.getElementById(id);
  if (!element) return;
  element.textContent = value;
}

function buildUrl(path, parameters = {}) {
  const query = new URLSearchParams();
  Object.entries(parameters).forEach(([key, value]) => {
    if (value !== undefined && value !== null && value !== "") {
      query.set(key, value);
    }
  });
  const queryString = query.toString();
  return queryString ? `${path}?${queryString}` : path;
}

function getDisplayValue(value, fallback = "—") {
  if (value === null || value === undefined || value === "") {
    return fallback;
  }
  return String(value);
}

function toSafeLowerCase(value) {
  return String(value ?? "").toLowerCase();
}

function parseDateTimeOrNull(value) {
  if (!value) {
    return null;
  }
  const parsed = new Date(value);
  if (Number.isNaN(parsed.getTime())) {
    return null;
  }
  return parsed;
}

function isSameLocalDate(dateA, dateB) {
  return (
    dateA.getFullYear() === dateB.getFullYear() &&
    dateA.getMonth() === dateB.getMonth() &&
    dateA.getDate() === dateB.getDate()
  );
}

function getStartOfLocalWeek(referenceDate = new Date()) {
  const start = new Date(
    referenceDate.getFullYear(),
    referenceDate.getMonth(),
    referenceDate.getDate(),
    0,
    0,
    0,
    0,
  );
  const dayOfWeek = start.getDay();
  const daysFromMonday = dayOfWeek === 0 ? 6 : dayOfWeek - 1;
  start.setDate(start.getDate() - daysFromMonday);
  return start;
}

function isDateInCurrentWeek(value, referenceDate = new Date()) {
  const targetDate = parseDateTimeOrNull(value);
  if (!targetDate) return false;

  const weekStart = getStartOfLocalWeek(referenceDate);
  const nextWeekStart = new Date(weekStart);
  nextWeekStart.setDate(nextWeekStart.getDate() + 7);

  return targetDate >= weekStart && targetDate < nextWeekStart;
}

function getFollowUpStatusCode(followUp, referenceDate = new Date()) {
  if (!followUp || followUp.status !== "scheduled") {
    return "unplanned";
  }

  const scheduledDate = parseDateTimeOrNull(followUp.scheduledAt);
  if (!scheduledDate) {
    return "unplanned";
  }

  if (scheduledDate.getTime() < referenceDate.getTime()) {
    return "overdue";
  }

  if (isSameLocalDate(scheduledDate, referenceDate)) {
    return "today";
  }

  return "scheduled";
}

function getFollowUpStatusLabel(statusCode) {
  return FOLLOW_UP_STATUS_DEFINITIONS[statusCode]?.label || "尚未安排";
}

function getPriorityLabel(priority) {
  const labels = { normal: "一般", high: "高", urgent: "緊急" };
  return labels[priority] || "一般";
}

function formatTaskTime(value) {
  const parsed = parseDateTimeOrNull(value);
  if (!parsed) return "—";
  return new Intl.DateTimeFormat("zh-TW", {
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  }).format(parsed);
}

function formatTaskDate(value) {
  const parsed = parseDateTimeOrNull(value);
  if (!parsed) return "日期未定";
  return new Intl.DateTimeFormat("zh-TW", {
    month: "numeric",
    day: "numeric",
  }).format(parsed);
}

function getOverdueDayCount(value, referenceDate = new Date()) {
  const parsed = parseDateTimeOrNull(value);
  if (!parsed || parsed.getTime() >= referenceDate.getTime()) return 0;

  const scheduledDay = new Date(
    parsed.getFullYear(),
    parsed.getMonth(),
    parsed.getDate(),
  );
  const referenceDay = new Date(
    referenceDate.getFullYear(),
    referenceDate.getMonth(),
    referenceDate.getDate(),
  );

  return Math.max(
    1,
    Math.floor((referenceDay.getTime() - scheduledDay.getTime()) / 86400000),
  );
}

function toDateInputValue(value) {
  const parsed = parseDateTimeOrNull(value);
  if (!parsed) return "";
  const year = parsed.getFullYear();
  const month = String(parsed.getMonth() + 1).padStart(2, "0");
  const day = String(parsed.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function toTimeInputValue(value) {
  const parsed = parseDateTimeOrNull(value);
  if (!parsed) return "";
  return `${String(parsed.getHours()).padStart(2, "0")}:${String(
    parsed.getMinutes(),
  ).padStart(2, "0")}`;
}

function combineLocalDateTime(dateValue, timeValue) {
  if (!dateValue || !timeValue) return null;
  const value = `${dateValue}T${timeValue}:00`;
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : value;
}

function getStartOfLocalDay(value = new Date()) {
  const parsed =
    value instanceof Date ? new Date(value) : parseDateTimeOrNull(value);
  if (!parsed) return null;
  return new Date(
    parsed.getFullYear(),
    parsed.getMonth(),
    parsed.getDate(),
    0,
    0,
    0,
    0,
  );
}

function addLocalDays(value, amount) {
  const date =
    value instanceof Date ? new Date(value) : parseDateTimeOrNull(value);
  if (!date) return null;
  date.setDate(date.getDate() + amount);
  return date;
}

function toLocalDateKey(value) {
  const parsed = value instanceof Date ? value : parseDateTimeOrNull(value);
  if (!parsed) return "";
  return `${parsed.getFullYear()}-${String(parsed.getMonth() + 1).padStart(2, "0")}-${String(parsed.getDate()).padStart(2, "0")}`;
}

function parseLocalDateKey(value) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(String(value || ""))) return null;
  const [year, month, day] = value.split("-").map(Number);
  const parsed = new Date(year, month - 1, day, 0, 0, 0, 0);
  return Number.isNaN(parsed.getTime()) || toLocalDateKey(parsed) !== value
    ? null
    : parsed;
}

function syncCalendarUrl({ replace = true } = {}) {
  setCalendarStateInUrl(
    {
      date: toLocalDateKey(state.calendarAnchorDate),
      view: state.calendarView,
    },
    { replace },
  );
}

function applyCalendarStateFromUrl({ followRangeWhenMissing = true } = {}) {
  const calendarState = getCalendarStateFromUrl(state.range);
  const dateKey =
    calendarState.hasExplicitDate || !followRangeWhenMissing
      ? calendarState.date
      : getCalendarAnchorForRange(state.range);
  state.calendarAnchorDate = parseLocalDateKey(dateKey) || new Date();
  state.calendarView = calendarState.view;
}

function alignCalendarToAnalysisRange() {
  state.calendarAnchorDate =
    parseLocalDateKey(getCalendarAnchorForRange(state.range)) || new Date();
  syncCalendarUrl();
  renderCalendar();
}

function formatCalendarDayLabel(value, options = {}) {
  const parsed = value instanceof Date ? value : parseDateTimeOrNull(value);
  if (!parsed) return "—";
  return new Intl.DateTimeFormat("zh-TW", options).format(parsed);
}

function getActivityDateValue(activity) {
  return activity?.activityAt ?? activity?.activityDate ?? null;
}

function getActivitySummaryValue(activity) {
  return activity?.summary ?? activity?.description ?? null;
}

function getActivityTypeLabel(activityType) {
  if (!activityType) return "互動紀錄";
  return state.activityTypeLabelMap.get(activityType) || activityType;
}

function formatDateTime(value) {
  const parsed = parseDateTimeOrNull(value);
  if (!parsed) {
    return "—";
  }
  return new Intl.DateTimeFormat("zh-TW", {
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  }).format(parsed);
}

function createActivityCell(text) {
  const cell = document.createElement("td");
  cell.className = "py-3 px-4";
  cell.textContent = text || "—";
  return cell;
}

function renderActivityTable() {
  const tableBody = document.getElementById("activityTableBody");
  if (!tableBody) return;
  tableBody.replaceChildren();

  if (state.isActivityLoading || state.activityLoadError || state.activityItems.length === 0) {
    const row = document.createElement("tr");
    const cell = createActivityCell(
      state.isActivityLoading
        ? "正在載入活動紀錄……"
        : state.activityLoadError
          ? `活動載入失敗：${state.activityLoadError.message || "請稍後再試"}`
          : "所選月份沒有活動紀錄",
    );
    cell.colSpan = 5;
    cell.className = "py-8 px-4 text-center text-on-surface-variant";
    row.appendChild(cell);
    tableBody.appendChild(row);
  } else {
    const fragment = document.createDocumentFragment();
    state.activityItems.forEach((activity) => {
      const row = document.createElement("tr");
      row.appendChild(createActivityCell(formatDateTime(activity.activityAt)));
      row.appendChild(
        createActivityCell(
          activity.customerName
            ? `${activity.customerName}（${activity.customerId || "—"}）`
            : activity.customerId,
        ),
      );
      row.appendChild(
        createActivityCell(
          activity.activityTypeName || getActivityTypeLabel(activity.activityType),
        ),
      );
      row.appendChild(createActivityCell(getActivitySummaryValue(activity)));
      row.appendChild(createActivityCell(activity.result || activity.note));
      fragment.appendChild(row);
    });
    tableBody.appendChild(fragment);
  }

  const displayPage = state.activityTotalPages === 0 ? 0 : state.activityPage + 1;
  setText(
    "activityPaginationInfo",
    `共 ${state.activityTotalElements} 筆，顯示第 ${displayPage} / ${state.activityTotalPages} 頁`,
  );
  setText("activityPageIndicator", `第 ${displayPage} / ${state.activityTotalPages} 頁`);
  const previousButton = document.getElementById("activityPreviousButton");
  const nextButton = document.getElementById("activityNextButton");
  if (previousButton) previousButton.disabled = state.isActivityLoading || state.activityPage <= 0;
  if (nextButton) {
    nextButton.disabled =
      state.isActivityLoading ||
      state.activityTotalPages === 0 ||
      state.activityPage + 1 >= state.activityTotalPages;
  }
}

async function loadActivityPage(page = 0) {
  if (!state.salespersonId) return;
  const range = state.range;
  state.isActivityLoading = true;
  state.activityLoadError = null;
  renderActivityTable();
  setText("activityPeriodLabel", `${range.label} 的業務活動`);

  try {
    const result = await getSalesActivities({
      salespersonId: state.salespersonId,
      from: range.from,
      to: range.to,
      page,
      size: state.activityPageSize,
    });
    state.activityItems = result.items;
    state.activityPage = result.page;
    state.activityPageSize = result.size;
    state.activityTotalElements = result.totalElements;
    state.activityTotalPages = result.totalPages;
  } catch (error) {
    state.activityItems = [];
    state.activityPage = 0;
    state.activityTotalElements = 0;
    state.activityTotalPages = 0;
    state.activityLoadError = error;
  } finally {
    state.isActivityLoading = false;
    renderActivityTable();
  }
}

function isCurrentMonth(value, referenceDate = new Date()) {
  const parsed = parseDateTimeOrNull(value);
  if (!parsed) {
    return false;
  }

  return (
    parsed.getFullYear() === referenceDate.getFullYear() &&
    parsed.getMonth() === referenceDate.getMonth()
  );
}

function formatDateTimeOrFallback(value, fallbackText) {
  const parsed = parseDateTimeOrNull(value);
  if (!parsed) {
    return fallbackText;
  }
  return formatDateTime(value);
}

function formatCsvDateTime(value) {
  const parsed = parseDateTimeOrNull(value);
  if (!parsed) {
    return "";
  }
  return formatDateTime(value);
}

function formatCurrency(value) {
  if (typeof value !== "number") {
    return "—";
  }
  return `NT$ ${new Intl.NumberFormat("zh-TW").format(value)}`;
}

function formatBudgetRange(budgetMin, budgetMax) {
  if (typeof budgetMin !== "number" && typeof budgetMax !== "number") {
    return "—";
  }
  if (typeof budgetMin === "number" && typeof budgetMax === "number") {
    return `${formatCurrency(budgetMin)} ~ ${formatCurrency(budgetMax)}`;
  }
  if (typeof budgetMin === "number") {
    return `${formatCurrency(budgetMin)} 以上`;
  }
  return `${formatCurrency(budgetMax)} 以下`;
}

function getAvatarText(name) {
  return (
    String(name ?? "客")
      .trim()
      .charAt(0) || "客"
  );
}

function updatePageMessage(message = "", type = "info") {
  const element = document.getElementById("pageStateMessage");
  if (!element) return;

  element.className = `${PAGE_MESSAGE_CLASS} ${PAGE_MESSAGE_HIDDEN_CLASS}`;
  element.textContent = "";

  if (!message) {
    return;
  }

  const toneClassMap = {
    info: "text-on-surface-variant",
    warning: "text-on-secondary-container",
    error: "text-error",
  };

  element.className = `${PAGE_MESSAGE_CLASS} ${toneClassMap[type] || toneClassMap.info}`;
  element.textContent = message;
}

function showLoadingState() {
  updatePageMessage("資料載入中…", "info");
  setText("resultCount", "資料載入中…");
}

function hideLoadingState() {
  updatePageMessage("");
}

function showDataLoadError() {
  updatePageMessage("工作台資料載入失敗，請確認後端服務與資料庫連線。", "error");
  setText("resultCount", "資料載入失敗");
}

function showCustomerLoadError() {
  updatePageMessage("客戶資料載入失敗", "error");
  setText("resultCount", "客戶資料載入失敗");
}

function showInvalidSalespersonState() {
  updatePageMessage("找不到指定業務資料", "warning");
  setText("resultCount", "找不到指定業務資料");
}

function showEmptySalespersonCustomersState() {
  hideLoadingState();
}

function getStageBadgeClass(stageCode) {
  const stageClassMap = {
    assignedCustomer: "is-neutral",
    requirementConfirmed: "is-neutral",
    storeExperienceCompleted: "is-warning",
    quotationSent: "is-warning",
    contractSigned: "is-success",
    dealCompleted: "is-success",
  };
  return `erp-badge ${stageClassMap[stageCode] || "is-neutral"}`;
}

function buildCustomerViewModel({
  customer,
  opportunities,
  activities,
  followUps,
}) {
  const primaryOpportunity = selectPrimaryOpportunity(opportunities);

  const latestActivity =
    [...activities].sort((a, b) => {
      const dateA = parseDateTimeOrNull(getActivityDateValue(a));
      const dateB = parseDateTimeOrNull(getActivityDateValue(b));
      return (dateB?.getTime() || 0) - (dateA?.getTime() || 0);
    })[0] || null;

  const activeFollowUp =
    [...followUps]
      .filter((item) => item.status === "scheduled")
      .sort((a, b) => {
        const dateA = parseDateTimeOrNull(a.scheduledAt);
        const dateB = parseDateTimeOrNull(b.scheduledAt);
        return (
          (dateA?.getTime() || Number.MAX_SAFE_INTEGER) -
          (dateB?.getTime() || Number.MAX_SAFE_INTEGER)
        );
      })[0] || null;

  const latestFollowUpHistory =
    [...followUps].sort((a, b) => {
      const dateA = parseDateTimeOrNull(
        a.updatedAt || a.completedAt || a.cancelledAt || a.scheduledAt,
      );
      const dateB = parseDateTimeOrNull(
        b.updatedAt || b.completedAt || b.cancelledAt || b.scheduledAt,
      );
      return (dateB?.getTime() || 0) - (dateA?.getTime() || 0);
    })[0] || null;

  const stageCode = primaryOpportunity?.stage || "assignedCustomer";
  const stageLabel = stageCode
    ? state.stageLabelMap.get(stageCode) || stageCode
    : null;
  const stageOrder = stageCode
    ? (state.stageOrderMap.get(stageCode) ?? null)
    : null;
  const opportunityStatus = primaryOpportunity?.status || null;
  const followUpStatusCode = getFollowUpStatusCode(activeFollowUp);
  const completedThisWeekFollowUps = followUps.filter(
    (item) =>
      item.status === "completed" &&
      isDateInCurrentWeek(item.completedAt || item.updatedAt),
  );

  return {
    customerId: customer.customerId,
    name: customer.name,
    phone: customer.phone,
    email: customer.email,
    customerSource: customer.customerSource,
    createdAt: customer.createdAt,
    budgetMin: customer.budgetMin,
    budgetMax: customer.budgetMax,
    preferredBrand: customer.preferredBrand,
    preferredModel: customer.preferredModel,
    preferredVehicle:
      `${getDisplayValue(customer.preferredBrand)} ${getDisplayValue(customer.preferredModel)}`.trim(),
    stage: stageCode,
    opportunityStageCode: stageCode,
    opportunityStageLabel: stageLabel,
    opportunityStageOrder: stageOrder,
    opportunityStatus,
    opportunityId: primaryOpportunity?.opportunityId || null,
    expectedAmount: primaryOpportunity?.expectedAmount ?? null,
    quotedAmount: primaryOpportunity?.quotedAmount ?? null,
    lastContactAt: getActivityDateValue(latestActivity),
    latestActivityType: latestActivity?.activityType || null,
    latestActivityTypeLabel: latestActivity
      ? getActivityTypeLabel(latestActivity.activityType)
      : null,
    latestActivitySummary: getActivitySummaryValue(latestActivity),
    latestActivityResult: latestActivity?.result || null,
    currentFollowUp: activeFollowUp,
    latestFollowUpHistory,
    nextFollowUpAt: activeFollowUp?.scheduledAt ?? null,
    followUpStatusCode,
    followUpStatusLabel: getFollowUpStatusLabel(followUpStatusCode),
    followUpType: activeFollowUp?.followUpType || null,
    followUpTypeLabel: activeFollowUp
      ? getActivityTypeLabel(activeFollowUp.followUpType)
      : null,
    followUpPurpose: activeFollowUp?.purpose || null,
    followUpPriority: activeFollowUp?.priority || "normal",
    isOverdue: followUpStatusCode === "overdue",
    hasCompletedThisWeek: completedThisWeekFollowUps.length > 0,
    completedThisWeekCount: completedThisWeekFollowUps.length,
    note: customer.note || "",
  };
}

function rebuildCustomerViewModels() {
  const opportunityMapByCustomer = new Map();
  for (const opportunity of state.opportunities) {
    const list = opportunityMapByCustomer.get(opportunity.customerId) || [];
    list.push(opportunity);
    opportunityMapByCustomer.set(opportunity.customerId, list);
  }

  const activityMapByCustomer = new Map();
  for (const activity of [...state.activities, ...state.localActivities]) {
    const list = activityMapByCustomer.get(activity.customerId) || [];
    list.push(activity);
    activityMapByCustomer.set(activity.customerId, list);
  }

  const followUpMapByCustomer = new Map();
  for (const followUp of state.followUps) {
    if (followUp.salespersonId !== state.salespersonId) continue;
    const list = followUpMapByCustomer.get(followUp.customerId) || [];
    list.push(followUp);
    followUpMapByCustomer.set(followUp.customerId, list);
  }

  state.customers = state.assignedCustomers.map((customer) => {
    const customerOpportunities =
      opportunityMapByCustomer.get(customer.customerId) || [];
    const ownOpportunities = customerOpportunities.filter(
      (item) => item.ownerSalespersonId === state.salespersonId,
    );

    return buildCustomerViewModel({
      customer,
      opportunities:
        ownOpportunities.length > 0 ? ownOpportunities : customerOpportunities,
      activities: activityMapByCustomer.get(customer.customerId) || [],
      followUps: followUpMapByCustomer.get(customer.customerId) || [],
    });
  });

  updateKpis();
  renderCalendar();
}

async function initializePageData() {
  state.range = setSalesRangeInUrl(state.range);
  applyCalendarStateFromUrl();
  syncCalendarUrl();
  const params = new URLSearchParams(window.location.search);
  const activityRangeFromInput = document.getElementById("activityRangeFromInput");
  const activityRangeToInput = document.getElementById("activityRangeToInput");
  if (activityRangeFromInput) activityRangeFromInput.value = state.range.from;
  if (activityRangeToInput) activityRangeToInput.value = state.range.inclusiveTo;
  let requestedSalespersonId = String(params.get("salespersonId") || "")
    .trim()
    .toUpperCase();
  const currentUser = window.CurrentUser?.getCurrentUser();
  let ownProfile = null;

  if (currentUser?.role === "SALES") {
    ownProfile = await requestJson("/api/sales/me");
    requestedSalespersonId = String(ownProfile?.salespersonId || "")
      .trim()
      .toUpperCase();
    params.set("salespersonId", requestedSalespersonId);
  }

  if (!requestedSalespersonId) {
    state.hasValidSalesperson = false;
    resetForInvalidSalesperson();
    showInvalidSalespersonState();
    return;
  }

  state.salespersonId = requestedSalespersonId;

  let salespersonPayload = ownProfile;
  try {
    if (!salespersonPayload) {
      salespersonPayload = await requestJson(
        `${getSalespersonApiBase(requestedSalespersonId)}`,
      );
    }
  } catch (error) {
    error.loadTarget = "salesperson";
    throw error;
  }

  const salesperson = normalizeSalespersonDetail(salespersonPayload);
  const isValid = Boolean(
    salesperson &&
    salesperson.salespersonId === requestedSalespersonId,
  );

  if (!isValid) {
    state.hasValidSalesperson = false;
    resetForInvalidSalesperson();
    showInvalidSalespersonState();
    return;
  }

  if (salesperson.employmentStatus !== "ACTIVE") {
    state.hasValidSalesperson = false;
    resetForInvalidSalesperson();
    updatePageMessage("此業務人員目前無法使用，請返回業務清單。", "warning");
    return;
  }

  state.hasValidSalesperson = true;
  state.salesperson = salesperson;
  initializeSalespersonContext();

  const [customerItemsResult, followUpsResult, dictionariesResult] =
    await Promise.allSettled([
      requestJson(`${getSalespersonApiBase(requestedSalespersonId)}/customers`),
      loadCustomerFollowUps(requestedSalespersonId),
      getSalesDictionaries(),
    ]);

  if (followUpsResult.status === "fulfilled") {
    state.followUps = followUpsResult.value;
  }

  if (customerItemsResult.status !== "fulfilled") {
    const error = customerItemsResult.reason;
    error.loadTarget = "customers";
    throw error;
  }

  if (followUpsResult.status !== "fulfilled") {
    const error = followUpsResult.reason;
    error.loadTarget = "followUps";
    throw error;
  }

  if (dictionariesResult.status !== "fulfilled") {
    const error = dictionariesResult.reason;
    error.loadTarget = "dictionaries";
    throw error;
  }

  const customerItems = customerItemsResult.value;
  const followUps = followUpsResult.value;
  const dictionaries = dictionariesResult.value;

  const dictionaryStageMap = new Map(
    (dictionaries.salesStages || []).map((item) => [item.code, item]),
  );
  const normalizedSalesStages = SALES_STAGE_DEFINITIONS.map((definition) => {
    const dictionaryStage = dictionaryStageMap.get(definition.code);
    return {
      code: definition.code,
      label: dictionaryStage?.label || definition.label,
      order: Number.isFinite(dictionaryStage?.order)
        ? dictionaryStage.order
        : definition.order,
    };
  }).sort((a, b) => a.order - b.order);

  state.stageLabelMap = new Map(
    normalizedSalesStages.map((item) => [item.code, item.label]),
  );
  state.sourceLabelMap = new Map(
    (dictionaries.customerSources || []).map((item) => [item.code, item.label]),
  );
  state.opportunityStatusLabelMap = new Map(
    (dictionaries.opportunityStatuses || []).map((item) => [
      item.code,
      item.label,
    ]),
  );
  state.activityTypeLabelMap = new Map(
    (dictionaries.activityTypes || []).map((item) => [item.code, item.label]),
  );
  state.stageOrderMap = new Map(
    normalizedSalesStages.map((item) => [item.code, item.order]),
  );

  populateStageFilterOptions(normalizedSalesStages);

  applyCustomerWorkspacePayload(Array.isArray(customerItems) ? customerItems : []);
  state.followUps = followUps;
  state.localActivities = [];
  rebuildCustomerViewModels();

  state.filteredCustomers = [...state.customers];
  state.currentPage = 1;
  state.activeCustomerId = null;
  state.activeFollowUpId = null;
  state.searchInputValue = "";
  state.searchKeyword = "";
  state.stage = "";
  state.followUpStatus = "";
  state.kpiFilter = "";
  state.calendarListFilter = "pending";
  initializeSalespersonContext();
  await loadActivityPage(0);
}

async function reloadWorkspaceData() {
  const baseUrl = getSalespersonApiBase();
  const [customerItems, followUpPayload] = await Promise.all([
    requestJson(`${baseUrl}/customers`),
    requestJson(`${baseUrl}/follow-ups`),
  ]);

  applyCustomerWorkspacePayload(Array.isArray(customerItems) ? customerItems : []);
  state.followUps = Array.isArray(followUpPayload?.customerFollowUps)
    ? normalizeFollowUps(followUpPayload.customerFollowUps)
    : [];
  state.localActivities = [];
  rebuildCustomerViewModels();
  applyFilters();
  renderCalendar();
}

function setFollowUpMutationPending(isPending) {
  state.isSavingFollowUp = isPending;
  [
    "followUpSaveButton",
    "followUpCompleteButton",
    "followUpCancelTaskButton",
    "calendarEventRescheduleButton",
    "calendarEventCompleteButton",
    "calendarEventCancelButton",
  ].forEach((id) => {
    const button = document.getElementById(id);
    if (button) {
      button.disabled = isPending;
    }
  });
}

function setWorkspaceInteractive(isEnabled) {
  document.querySelectorAll("[data-kpi-filter]").forEach((button) => {
    button.disabled = !isEnabled;
  });

  ["calendarAddFollowUpButton", "exportButton"].forEach((id) => {
    const button = document.getElementById(id);
    if (button) {
      button.disabled = !isEnabled;
    }
  });

  if (!isEnabled) {
    setFollowUpMutationPending(true);
    return;
  }

  setFollowUpMutationPending(false);
}

function resetForInvalidSalesperson() {
  state.salespersonId = null;
  state.salesperson = null;
  state.assignedCustomers = [];
  state.opportunities = [];
  state.activities = [];
  state.localActivities = [];
  state.followUps = [];
  state.customers = [];
  state.filteredCustomers = [];
  state.searchInputValue = "";
  state.searchKeyword = "";
  state.stage = "";
  state.followUpStatus = "";
  state.kpiFilter = "";
  state.calendarListFilter = "pending";
  state.currentPage = 1;
  state.activeCustomerId = null;
  state.activeCalendarFollowUpId = null;
  state.isSavingFollowUp = false;
  setText("breadcrumbSalespersonName", "找不到業務");
  setText("salespersonAvatar", "—");
  setText("pageTitle", "找不到指定業務");
  setText("salespersonId", "—");
  setText("salespersonPhone", "—");
  setText("salespersonEmail", "—");
  setText("tableSalespersonName", "—");
  setText("totalCustomers", "0");
  setText("newCustomers", "0");
  setText("activeCustomers", "0");
  setText("overdueCustomers", "0");
  document.title = "找不到指定業務 - 業務客戶工作台 | 智富車庫 ERP";
}

function populateStageFilterOptions(stageItems) {
  const stageFilter = document.getElementById("stageFilter");
  if (!stageFilter) return;

  stageFilter.replaceChildren();

  const defaultOption = document.createElement("option");
  defaultOption.value = "";
  defaultOption.textContent = "全部階段";
  stageFilter.appendChild(defaultOption);

  const stageItemMap = new Map(
    stageItems
      .filter((item) => SALES_STAGE_CODE_SET.has(item.code))
      .map((item) => [item.code, item]),
  );

  for (const definition of WORKBENCH_STAGE_FILTER_DEFINITIONS) {
    const stage = stageItemMap.get(definition.code) || definition;
    const option = document.createElement("option");
    option.value = definition.code;
    option.textContent = stage.label || definition.label;
    stageFilter.appendChild(option);
  }
}

function initializeSalespersonContext() {
  if (!state.salesperson) {
    return;
  }

  const salesperson = state.salesperson;

  setText("breadcrumbSalespersonName", salesperson.name);
  setText("salespersonAvatar", getAvatarText(salesperson.name));
  setText("pageTitle", `${salesperson.name}的客戶工作台`);
  setText("salespersonId", salesperson.salespersonId);
  setText("salespersonPhone", getDisplayValue(salesperson.phone));
  setText("salespersonEmail", getDisplayValue(salesperson.email));
  setText("tableSalespersonName", salesperson.name);

  document.title = `${salesperson.name}的客戶工作台 | 智富車庫 ERP`;
  updateKpis();
}

function customerMatchesKpiFilter(customer, filterCode) {
  switch (filterCode) {
    case "today":
      return customer.followUpStatusCode === "today";
    case "overdue":
      return customer.followUpStatusCode === "overdue";
    case "unplanned":
      return (
        customer.opportunityStatus === "open" &&
        customer.followUpStatusCode === "unplanned"
      );
    case "completedThisWeek":
      return customer.hasCompletedThisWeek === true;
    default:
      return true;
  }
}

function renderKpiFilterState() {
  const activeDefinition = KPI_FILTER_DEFINITIONS[state.kpiFilter] || null;
  const hint = document.getElementById("activeKpiFilterHint");
  const isDisabled =
    state.isLoading || Boolean(state.loadError) || !state.hasValidSalesperson;

  document.querySelectorAll("[data-kpi-filter]").forEach((button) => {
    const filterCode = button.dataset.kpiFilter || "";
    const isActive = filterCode === state.kpiFilter;
    button.classList.toggle("is-active", isActive);
    button.setAttribute("aria-pressed", String(isActive));
    button.disabled = isDisabled;
  });

  if (!hint) return;
  if (activeDefinition) {
    hint.textContent = `目前篩選：${activeDefinition.label}`;
    hint.classList.remove("hidden");
  } else {
    hint.textContent = "";
    hint.classList.add("hidden");
  }
}

function updateKpis() {
  if (!state.hasValidSalesperson) {
    setText("todayFollowUpCustomers", "0");
    setText("overdueFollowUpCustomers", "0");
    setText("unplannedFollowUpCustomers", "0");
    setText("completedThisWeekCustomers", "0");
    renderKpiFilterState();
    return;
  }

  const countCustomers = (filterCode) =>
    state.customers.filter((customer) =>
      customerMatchesKpiFilter(customer, filterCode),
    ).length;

  setText("todayFollowUpCustomers", String(countCustomers("today")));
  setText("overdueFollowUpCustomers", String(countCustomers("overdue")));
  setText("unplannedFollowUpCustomers", String(countCustomers("unplanned")));
  setText(
    "completedThisWeekCustomers",
    String(countCustomers("completedThisWeek")),
  );
  renderKpiFilterState();
}

function getTodayTaskCustomers() {
  const statusRank = { overdue: 0, today: 1 };
  const priorityRank = { urgent: 0, high: 1, normal: 2 };

  return state.customers
    .filter(
      (customer) =>
        customer.currentFollowUp &&
        ["overdue", "today"].includes(customer.followUpStatusCode),
    )
    .sort((customerA, customerB) => {
      const statusDifference =
        (statusRank[customerA.followUpStatusCode] ?? 9) -
        (statusRank[customerB.followUpStatusCode] ?? 9);
      if (statusDifference !== 0) return statusDifference;

      const priorityDifference =
        (priorityRank[customerA.followUpPriority] ?? 9) -
        (priorityRank[customerB.followUpPriority] ?? 9);
      if (priorityDifference !== 0) return priorityDifference;

      const timeA =
        parseDateTimeOrNull(customerA.nextFollowUpAt)?.getTime() ||
        Number.MAX_SAFE_INTEGER;
      const timeB =
        parseDateTimeOrNull(customerB.nextFollowUpAt)?.getTime() ||
        Number.MAX_SAFE_INTEGER;
      return timeA - timeB;
    });
}

function getCalendarStatusCode(followUp, referenceDate = new Date()) {
  if (!followUp) return "scheduled";
  if (followUp.status === "completed") return "completed";
  if (followUp.status === "cancelled") return "cancelled";
  return getFollowUpStatusCode(followUp, referenceDate);
}

function getCalendarStatusLabel(statusCode) {
  return CALENDAR_STATUS_DEFINITIONS[statusCode]?.label || "已安排";
}

function getSalespersonCalendarFollowUps() {
  return state.followUps
    .filter(
      (followUp) =>
        followUp.salespersonId === state.salespersonId &&
        Boolean(parseDateTimeOrNull(followUp.scheduledAt)),
    )
    .sort((a, b) => {
      const timeA = parseDateTimeOrNull(a.scheduledAt)?.getTime() || 0;
      const timeB = parseDateTimeOrNull(b.scheduledAt)?.getTime() || 0;
      return timeA - timeB;
    });
}

function createCalendarLoadingState(icon, title, description = "") {
  const wrapper = document.createElement("div");
  wrapper.className = "calendar-loading-state";

  const iconElement = document.createElement("span");
  iconElement.className = "material-symbols-outlined text-[30px]";
  iconElement.textContent = icon;

  const titleElement = document.createElement("p");
  titleElement.className = "font-semibold text-sidebar-bg";
  titleElement.textContent = title;

  wrapper.append(iconElement, titleElement);
  if (description) {
    const descriptionElement = document.createElement("p");
    descriptionElement.className = "font-body-sm text-body-sm";
    descriptionElement.textContent = description;
    wrapper.appendChild(descriptionElement);
  }
  return wrapper;
}

function createCalendarEventButton(followUp, { compact = false } = {}) {
  const customer = getCustomerById(followUp.customerId);
  const statusCode = getCalendarStatusCode(followUp);
  const button = document.createElement("button");
  button.type = "button";
  button.className = `calendar-event is-${statusCode}`;
  button.dataset.action = "open-calendar-event";
  button.dataset.followUpId = followUp.followUpId;
  button.title = `${customer?.name || followUp.customerId}｜${followUp.purpose || "追蹤安排"}`;

  const time = document.createElement("span");
  time.className = "calendar-event-time";
  time.textContent = formatTaskTime(followUp.scheduledAt);

  const title = document.createElement("span");
  title.className = "calendar-event-title";
  title.textContent = customer?.name || followUp.customerId || "未知客戶";

  button.append(time, title);
  if (!compact) {
    const purpose = document.createElement("span");
    purpose.className = "calendar-event-purpose";
    purpose.textContent = followUp.purpose || "未填寫追蹤目的";
    button.appendChild(purpose);
  }
  return button;
}

function getCalendarEventsByDate() {
  const map = new Map();
  getSalespersonCalendarFollowUps().forEach((followUp) => {
    const key = toLocalDateKey(followUp.scheduledAt);
    const list = map.get(key) || [];
    list.push(followUp);
    map.set(key, list);
  });
  return map;
}

function updateCalendarHeader() {
  const anchor = state.calendarAnchorDate;
  const title = document.getElementById("calendarRangeTitle");
  if (!title) return;

  if (state.calendarView === "week") {
    const weekStart = getStartOfLocalWeek(anchor);
    const weekEnd = addLocalDays(weekStart, 6);
    const sameMonth = weekStart.getMonth() === weekEnd.getMonth();
    const startLabel = formatCalendarDayLabel(weekStart, {
      month: "numeric",
      day: "numeric",
    });
    const endLabel = formatCalendarDayLabel(weekEnd, {
      month: sameMonth ? undefined : "numeric",
      day: "numeric",
    });
    title.textContent = `${weekStart.getFullYear()} 年 ${startLabel}－${endLabel}`;
  } else {
    const monthLabel = formatCalendarDayLabel(anchor, {
      year: "numeric",
      month: "long",
    });
    if (state.calendarView === "list") {
      const listFilter = CALENDAR_LIST_FILTER_CODE_SET.has(
        state.calendarListFilter,
      )
        ? state.calendarListFilter
        : "pending";
      title.textContent =
        listFilter === "monthAll"
          ? `${monthLabel}全部追蹤`
          : listFilter === "rangeAll"
            ? `${state.range.label} 分析期間全部追蹤`
            : CALENDAR_LIST_FILTER_DEFINITIONS[listFilter].label;
    } else {
      title.textContent = monthLabel;
    }
  }

  document.querySelectorAll("[data-calendar-view]").forEach((button) => {
    const isActive = button.dataset.calendarView === state.calendarView;
    button.classList.toggle("is-active", isActive);
    button.setAttribute("aria-pressed", String(isActive));
  });
}

function renderMonthCalendar(container, eventsByDate) {
  const anchor = state.calendarAnchorDate;
  const monthStart = new Date(anchor.getFullYear(), anchor.getMonth(), 1);
  const gridStart = getStartOfLocalWeek(monthStart);
  const today = new Date();
  const weekdayLabels = [
    "週一",
    "週二",
    "週三",
    "週四",
    "週五",
    "週六",
    "週日",
  ];

  const grid = document.createElement("div");
  grid.className = "calendar-month-grid";

  weekdayLabels.forEach((label) => {
    const heading = document.createElement("div");
    heading.className = "calendar-weekday-heading";
    heading.textContent = label;
    grid.appendChild(heading);
  });

  for (let index = 0; index < 42; index += 1) {
    const date = addLocalDays(gridStart, index);
    const dateKey = toLocalDateKey(date);
    const dayEvents = eventsByDate.get(dateKey) || [];
    const cell = document.createElement("div");
    cell.className = "calendar-day-cell";
    cell.dataset.action = "create-follow-up-on-date";
    cell.dataset.date = dateKey;
    cell.tabIndex = 0;
    cell.setAttribute("role", "button");
    cell.setAttribute(
      "aria-label",
      `${formatCalendarDayLabel(date, { year: "numeric", month: "long", day: "numeric" })}新增追蹤`,
    );

    if (date.getMonth() !== anchor.getMonth()) {
      cell.classList.add("is-outside-month");
    }
    if (isSameLocalDate(date, today)) {
      cell.classList.add("is-today");
    }

    const header = document.createElement("div");
    header.className = "calendar-day-header";
    const number = document.createElement("span");
    number.className = "calendar-day-number";
    number.textContent = String(date.getDate());
    const addIcon = document.createElement("span");
    addIcon.className = "calendar-day-add material-symbols-outlined";
    addIcon.textContent = "add_circle";
    header.append(number, addIcon);

    const eventList = document.createElement("div");
    eventList.className = "calendar-event-list";
    dayEvents.slice(0, 3).forEach((followUp) => {
      eventList.appendChild(
        createCalendarEventButton(followUp, { compact: true }),
      );
    });
    if (dayEvents.length > 3) {
      const more = document.createElement("p");
      more.className = "calendar-more-events";
      more.textContent = `另有 ${dayEvents.length - 3} 筆`;
      eventList.appendChild(more);
    }

    cell.append(header, eventList);
    grid.appendChild(cell);
  }

  container.appendChild(grid);
}

function renderWeekCalendar(container, eventsByDate) {
  const weekStart = getStartOfLocalWeek(state.calendarAnchorDate);
  const today = new Date();
  const grid = document.createElement("div");
  grid.className = "calendar-week-grid";

  for (let index = 0; index < 7; index += 1) {
    const date = addLocalDays(weekStart, index);
    const dateKey = toLocalDateKey(date);
    const column = document.createElement("section");
    column.className = "calendar-week-column";
    if (isSameLocalDate(date, today)) column.classList.add("is-today");

    const header = document.createElement("div");
    header.className = "calendar-week-column-header";
    const dateLabel = document.createElement("span");
    dateLabel.className = "calendar-week-date";
    dateLabel.textContent = formatCalendarDayLabel(date, {
      weekday: "short",
      month: "numeric",
      day: "numeric",
    });
    const addButton = document.createElement("button");
    addButton.type = "button";
    addButton.className = "calendar-week-add-button";
    addButton.dataset.action = "create-follow-up-on-date";
    addButton.dataset.date = dateKey;
    addButton.setAttribute("aria-label", `${dateLabel.textContent}新增追蹤`);
    addButton.innerHTML =
      '<span class="material-symbols-outlined text-[19px]">add</span>';
    header.append(dateLabel, addButton);

    const eventList = document.createElement("div");
    eventList.className = "calendar-event-list";
    const dayEvents = eventsByDate.get(dateKey) || [];
    if (dayEvents.length === 0) {
      const empty = document.createElement("p");
      empty.className = "py-5 text-center text-xs text-on-surface-variant";
      empty.textContent = "尚無排程";
      eventList.appendChild(empty);
    } else {
      dayEvents.forEach((followUp) => {
        eventList.appendChild(createCalendarEventButton(followUp));
      });
    }

    column.append(header, eventList);
    grid.appendChild(column);
  }

  container.appendChild(grid);
}

function getCompletedThisWeekFollowUps() {
  return state.followUps
    .filter(
      (followUp) =>
        followUp.salespersonId === state.salespersonId &&
        followUp.status === "completed" &&
        isDateInCurrentWeek(followUp.completedAt || followUp.updatedAt),
    )
    .sort((a, b) => {
      const timeA = parseDateTimeOrNull(
        a.completedAt || a.updatedAt || a.scheduledAt,
      )?.getTime() || 0;
      const timeB = parseDateTimeOrNull(
        b.completedAt || b.updatedAt || b.scheduledAt,
      )?.getTime() || 0;
      return timeB - timeA;
    });
}

function getUnplannedCustomers() {
  return state.customers
    .filter(
      (customer) =>
        customer.opportunityStatus === "open" &&
        customer.followUpStatusCode === "unplanned",
    )
    .sort((a, b) => {
      const timeA = parseDateTimeOrNull(a.lastContactAt || a.createdAt)?.getTime() || 0;
      const timeB = parseDateTimeOrNull(b.lastContactAt || b.createdAt)?.getTime() || 0;
      return timeA - timeB;
    });
}

function getCalendarListItems() {
  const filterCode = CALENDAR_LIST_FILTER_CODE_SET.has(state.calendarListFilter)
    ? state.calendarListFilter
    : "pending";

  if (filterCode === "unplanned") {
    return getUnplannedCustomers().map((customer) => ({
      kind: "unplanned",
      customer,
      dateKey: "unplanned",
    }));
  }

  let followUps = [];
  if (filterCode === "pending") {
    followUps = getTodayTaskCustomers()
      .map((customer) => customer.currentFollowUp)
      .filter(Boolean);
  } else if (filterCode === "today" || filterCode === "overdue") {
    followUps = state.customers
      .filter((customer) => customer.followUpStatusCode === filterCode)
      .map((customer) => customer.currentFollowUp)
      .filter(Boolean);
  } else if (filterCode === "completedThisWeek") {
    followUps = getCompletedThisWeekFollowUps();
  } else if (filterCode === "monthAll") {
    const anchor = state.calendarAnchorDate;
    followUps = getSalespersonCalendarFollowUps().filter((followUp) => {
      const date = parseDateTimeOrNull(followUp.scheduledAt);
      return (
        date &&
        date.getFullYear() === anchor.getFullYear() &&
        date.getMonth() === anchor.getMonth()
      );
    });
  } else {
    followUps = getSalespersonCalendarFollowUps().filter((followUp) => {
      const dateKey = toLocalDateKey(followUp.scheduledAt);
      return dateKey >= state.range.from && dateKey < state.range.to;
    });
  }

  const items = followUps.map((followUp) => ({
    kind: "followUp",
    followUp,
    customer: getCustomerById(followUp.customerId),
    dateKey: toLocalDateKey(followUp.scheduledAt),
  }));

  return items;
}

function createCalendarListChip(text, className = "") {
  const chip = document.createElement("span");
  chip.className = `calendar-list-chip ${className}`.trim();
  chip.textContent = text;
  return chip;
}

function createCalendarListFilterBar(itemCount) {
  const bar = document.createElement("div");
  bar.className = "calendar-list-filter-bar";

  const summary = document.createElement("div");
  summary.className = "calendar-list-filter-summary";
  const summaryLabel = document.createElement("span");
  summaryLabel.textContent = "追蹤工作清單";
  const count = document.createElement("span");
  count.className = "calendar-list-count";
  count.textContent = String(itemCount);
  summary.append(summaryLabel, count);

  const actions = document.createElement("div");
  actions.className = "calendar-list-filter-actions";
  Object.entries(CALENDAR_LIST_FILTER_DEFINITIONS).forEach(
    ([filterCode, definition]) => {
      const button = document.createElement("button");
      button.type = "button";
      button.className = "calendar-list-filter-button";
      button.dataset.action = "set-calendar-list-filter";
      button.dataset.listFilter = filterCode;
      button.textContent = definition.label;
      const isActive = filterCode === state.calendarListFilter;
      button.classList.toggle("is-active", isActive);
      button.setAttribute("aria-pressed", String(isActive));
      actions.appendChild(button);
    },
  );

  bar.append(summary, actions);
  return bar;
}

function createCalendarWorkRow(item) {
  const { customer } = item;
  const row = document.createElement("article");
  row.className = "calendar-list-row";

  const timeColumn = document.createElement("div");
  const timeMain = document.createElement("span");
  timeMain.className = "calendar-list-time";
  const timeSub = document.createElement("span");
  timeSub.className = "calendar-list-time-sub";

  const content = document.createElement("div");
  content.className = "min-w-0";
  const customerButton = document.createElement("button");
  customerButton.type = "button";
  customerButton.className = "calendar-list-customer block";
  customerButton.dataset.action = "open-list-customer";
  customerButton.dataset.customerId = customer?.customerId || "";
  customerButton.textContent = customer
    ? `${customer.name}｜${customer.customerId}`
    : "未知客戶";

  const purpose = document.createElement("p");
  purpose.className = "calendar-list-purpose";
  const meta = document.createElement("div");
  meta.className = "calendar-list-meta";
  const actions = document.createElement("div");
  actions.className = "calendar-list-actions";

  if (item.kind === "unplanned") {
    row.classList.add("is-unplanned");
    timeMain.textContent = "未安排";
    timeSub.textContent = customer?.lastContactAt
      ? `上次互動 ${formatTaskDate(customer.lastContactAt)}`
      : "尚無互動紀錄";
    purpose.textContent = "尚未建立下一次追蹤安排";
    meta.append(
      createCalendarListChip(buildWorkbenchStageText(customer)),
      createCalendarListChip("尚未安排"),
    );

    const scheduleButton = document.createElement("button");
    scheduleButton.type = "button";
    scheduleButton.className = "erp-btn-primary erp-btn-sm";
    scheduleButton.dataset.action = "schedule-follow-up";
    scheduleButton.dataset.customerId = customer?.customerId || "";
    scheduleButton.textContent = "安排追蹤";
    actions.appendChild(scheduleButton);
  } else {
    const { followUp } = item;
    const statusCode = getCalendarStatusCode(followUp);
    row.classList.add(`is-${statusCode}`);

    if (statusCode === "overdue") {
      timeMain.textContent = `逾期 ${getOverdueDayCount(followUp.scheduledAt)} 天`;
      timeSub.textContent = `${formatTaskDate(followUp.scheduledAt)} ${formatTaskTime(followUp.scheduledAt)}`;
    } else {
      timeMain.textContent = formatTaskTime(followUp.scheduledAt);
      timeSub.textContent = formatTaskDate(followUp.scheduledAt);
    }

    purpose.textContent = followUp.purpose || "未填寫追蹤目的";
    meta.append(
      createCalendarListChip(getActivityTypeLabel(followUp.followUpType)),
      createCalendarListChip(buildWorkbenchStageText(customer)),
      createCalendarListChip(getCalendarStatusLabel(statusCode)),
    );
    if (followUp.priority === "high") {
      meta.appendChild(createCalendarListChip("高優先", "is-high"));
    } else if (followUp.priority === "urgent") {
      meta.appendChild(createCalendarListChip("緊急", "is-urgent"));
    }
    if (statusCode === "overdue") {
      meta.appendChild(createCalendarListChip("逾期追蹤", "is-overdue"));
    }

    if (followUp.status === "scheduled") {
      const completeButton = document.createElement("button");
      completeButton.type = "button";
      completeButton.className = "erp-btn-primary erp-btn-sm";
      completeButton.dataset.action = "quick-complete-follow-up";
      completeButton.dataset.customerId = customer?.customerId || "";
      completeButton.textContent = "快速完成";

      const rescheduleButton = document.createElement("button");
      rescheduleButton.type = "button";
      rescheduleButton.className = "erp-btn-secondary erp-btn-sm";
      rescheduleButton.dataset.action = "reschedule-follow-up";
      rescheduleButton.dataset.customerId = customer?.customerId || "";
      rescheduleButton.textContent = "重新安排";
      actions.append(completeButton, rescheduleButton);
    }

    const detailButton = document.createElement("button");
    detailButton.type = "button";
    detailButton.className = "erp-btn-secondary erp-btn-sm";
    detailButton.dataset.action = "open-calendar-event";
    detailButton.dataset.followUpId = followUp.followUpId;
    detailButton.textContent = "查看";
    actions.appendChild(detailButton);
  }

  content.append(customerButton, purpose, meta);
  row.append(timeColumn, content, actions);
  timeColumn.append(timeMain, timeSub);
  return row;
}

function renderListCalendar(container) {
  const items = getCalendarListItems();
  const list = document.createElement("div");
  list.className = "calendar-list-view";
  list.appendChild(createCalendarListFilterBar(items.length));

  if (items.length === 0) {
    list.appendChild(
      createCalendarLoadingState(
        state.calendarListFilter === "unplanned" ? "event_available" : "task_alt",
        "目前沒有符合條件的追蹤工作",
        "可切換清單條件，或點擊「新增追蹤」建立工作安排。",
      ),
    );
    container.appendChild(list);
    return;
  }

  const groupedItems = new Map();
  items.forEach((item) => {
    const listForKey = groupedItems.get(item.dateKey) || [];
    listForKey.push(item);
    groupedItems.set(item.dateKey, listForKey);
  });

  const dateKeys = [...groupedItems.keys()].sort((a, b) => {
    if (a === "unplanned") return 1;
    if (b === "unplanned") return -1;
    return a.localeCompare(b);
  });

  dateKeys.forEach((dateKey) => {
    const group = document.createElement("section");
    group.className = "calendar-list-group";
    const header = document.createElement("div");
    header.className = "calendar-list-date-header";
    const label = document.createElement("span");

    if (dateKey === "unplanned") {
      label.textContent = "尚未安排追蹤";
      const arrangeHint = document.createElement("span");
      arrangeHint.textContent = `${groupedItems.get(dateKey).length} 位客戶`;
      header.append(label, arrangeHint);
    } else {
      const date = parseLocalDateKey(dateKey);
      label.textContent = formatCalendarDayLabel(date, {
        weekday: "long",
        month: "long",
        day: "numeric",
      });
      const addButton = document.createElement("button");
      addButton.type = "button";
      addButton.className = "erp-btn-secondary erp-btn-sm";
      addButton.dataset.action = "create-follow-up-on-date";
      addButton.dataset.date = dateKey;
      addButton.textContent = "新增追蹤";
      header.append(label, addButton);
    }

    group.appendChild(header);
    groupedItems.get(dateKey).forEach((item) => {
      group.appendChild(createCalendarWorkRow(item));
    });
    list.appendChild(group);
  });

  container.appendChild(list);
}

function renderCalendar() {
  const viewport = document.getElementById("calendarViewport");
  if (!viewport) return;
  updateCalendarHeader();
  viewport.replaceChildren();

  if (state.isLoading) {
    viewport.appendChild(
      createCalendarLoadingState("hourglass_top", "正在整理追蹤行事曆..."),
    );
    return;
  }
  if (state.loadError) {
    viewport.appendChild(
      createCalendarLoadingState(
        "error",
        "行事曆載入失敗",
        "請重新整理頁面後再試。",
      ),
    );
    return;
  }
  if (!state.hasValidSalesperson) {
    viewport.appendChild(
      createCalendarLoadingState("person_off", "目前沒有可顯示的業務行事曆"),
    );
    return;
  }

  const eventsByDate = getCalendarEventsByDate();
  if (state.calendarView === "week") {
    renderWeekCalendar(viewport, eventsByDate);
  } else if (state.calendarView === "list") {
    renderListCalendar(viewport);
  } else {
    renderMonthCalendar(viewport, eventsByDate);
  }
}

function navigateCalendar(direction) {
  const anchor = new Date(state.calendarAnchorDate);
  if (state.calendarView === "week") {
    anchor.setDate(anchor.getDate() + direction * 7);
  } else {
    anchor.setMonth(anchor.getMonth() + direction, 1);
  }
  state.calendarAnchorDate = anchor;
  syncCalendarUrl();
  renderCalendar();
}

function setCalendarView(viewCode) {
  if (!CALENDAR_VIEW_CODE_SET.has(viewCode)) return;
  state.calendarView = viewCode;
  syncCalendarUrl();
  renderCalendar();
}

function openCalendarDateForNewFollowUp(dateKey = "") {
  const date = parseLocalDateKey(dateKey) || getStartOfLocalDay(new Date());
  openFollowUpModal(null, {
    mode: "create",
    presetDate: date,
    allowCustomerSelection: true,
  });
}

function getCustomerById(customerId) {
  return (
    state.customers.find((customer) => customer.customerId === customerId) ||
    null
  );
}

function buildStageText(stageCode) {
  if (!stageCode) {
    return "尚無商機";
  }
  if (
    stageCode === "contractProcess" ||
    CONTRACT_PROCESS_STAGE_CODE_SET.has(stageCode)
  ) {
    return "進入合約程序";
  }
  return state.stageLabelMap.get(stageCode) || stageCode;
}

function isContractProcessCustomer(customer) {
  return Boolean(
    customer &&
      (CONTRACT_PROCESS_STAGE_CODE_SET.has(customer.stage) ||
        (customer.stage === "quotationSent" && customer.hasLinkedOrder)),
  );
}

function buildWorkbenchStageText(customer) {
  return isContractProcessCustomer(customer)
    ? "進入合約程序"
    : buildStageText(customer?.stage);
}

function getNextSalespersonStageCode(stageCode) {
  return SALESPERSON_NEXT_STAGE_CODE_MAP[stageCode] || null;
}

function setLockedCurrentStageOption(customer) {
  const select = document.getElementById("modalCurrentCustomerStage");
  select.innerHTML = "";

  const option = document.createElement("option");
  option.value = customer?.stage || "";
  option.textContent = buildWorkbenchStageText(customer);
  option.selected = true;
  select.appendChild(option);

  select.disabled = true;
}

function setLockedNextStageOption(stageCode, label) {
  const select = document.getElementById("modalNextCustomerStage");
  select.innerHTML = "";

  const option = document.createElement("option");
  option.value = stageCode || "";
  option.textContent = label || "—";
  option.selected = true;
  select.appendChild(option);

  select.disabled = true;
  select.dataset.nextStageCode = stageCode || "";
}

function configureCustomerStageAdvanceControls(customer) {
  setLockedCurrentStageOption(customer);

  const advanceButton = document.getElementById(
    "modalSaveCustomerStageButton",
  );
  const message = document.getElementById("modalCustomerStageMessage");
  const nextStageCode = getNextSalespersonStageCode(customer?.stage);
  const hasOpenOpportunity =
    Boolean(customer?.opportunityId) && customer?.opportunityStatus === "open";
  const isAssignedWithoutOpportunity =
    !customer?.opportunityId && customer?.stage === "assignedCustomer";
  const canAdvance =
    (hasOpenOpportunity || isAssignedWithoutOpportunity) &&
    Boolean(nextStageCode);

  if (canAdvance) {
    setLockedNextStageOption(
      nextStageCode,
      `下一階段：${buildStageText(nextStageCode)}`,
    );
    advanceButton.disabled = false;
    advanceButton.textContent = "確認推進";
    message.textContent =
      "下一階段已由系統鎖定。按下確認後，系統會再次要求確認才執行推進。";
    return;
  }

  advanceButton.disabled = true;
  advanceButton.textContent = "確認推進";

  if (!customer?.opportunityId) {
    setLockedNextStageOption("", "尚無可推進階段");
    message.textContent = "此客戶尚無可修改的銷售商機";
    return;
  }
  if (customer.opportunityStatus !== "open") {
    setLockedNextStageOption("", "商機已關閉");
    message.textContent = "已關閉的商機不可修改";
    return;
  }
  if (customer.stage === "quotationSent") {
    if (customer.hasLinkedOrder) {
      setLockedNextStageOption("", "已進入合約程序");
      message.textContent =
        "已建立訂單關聯；合約簽署與成交階段由系統自動維護。";
    } else {
      setLockedNextStageOption("", "建立訂單後由系統同步");
      message.textContent =
        "報價已送出後不可手動推進；建立或關聯訂單後，工作台會顯示進入合約程序。";
    }
    return;
  }
  if (customer.stage === "contractSigned") {
    setLockedNextStageOption(
      "dealCompleted",
      "目前狀態：進入合約程序",
    );
    message.textContent = "合約與交車進度由訂單流程自動維護";
    return;
  }
  if (customer.stage === "dealCompleted") {
    setLockedNextStageOption("", "目前狀態：進入合約程序");
    message.textContent = "合約與交車進度由訂單流程自動維護";
    return;
  }

  setLockedNextStageOption("", "目前無法推進");
  message.textContent = "目前階段無法由業務工作台推進";
}

function buildOpportunityStatusText(statusCode) {
  if (!statusCode) {
    return "尚無商機";
  }
  return state.opportunityStatusLabelMap.get(statusCode) || statusCode;
}

function getAppliedFilterDescription() {
  const conditions = [];
  const keyword = state.searchKeyword.trim();
  const selectedStage = WORKBENCH_STAGE_FILTER_CODE_SET.has(state.stage)
    ? state.stage
    : "";

  if (keyword) {
    conditions.push(`關鍵字「${keyword}」`);
  }
  if (selectedStage) {
    conditions.push(`階段「${buildStageText(selectedStage)}」`);
  }
  if (FOLLOW_UP_FILTER_CODE_SET.has(state.followUpStatus)) {
    conditions.push(
      `追蹤狀態「${getFollowUpStatusLabel(state.followUpStatus)}」`,
    );
  }
  if (KPI_FILTER_CODE_SET.has(state.kpiFilter)) {
    conditions.push(
      `工作摘要「${KPI_FILTER_DEFINITIONS[state.kpiFilter].label}」`,
    );
  }

  return conditions.join("、");
}

function getEmptyStateConfig() {
  if (state.isLoading) {
    return {
      icon: "progress_activity",
      title: "客戶資料載入中",
      description: "正在整理此業務的客戶、銷售階段與最近互動。",
      isLoading: true,
      action: null,
    };
  }

  if (state.loadError) {
    return {
      icon: "error",
      title: "客戶資料載入失敗",
      description:
        "請重新整理頁面後再試；若問題持續發生，請檢查資料來源與瀏覽器主控台。",
      isLoading: false,
      action: null,
    };
  }

  if (!state.hasValidSalesperson) {
    return {
      icon: "person_off",
      title: "找不到指定業務資料",
      description: "網址中的業務識別碼不存在、已停用，或目前無法使用。",
      isLoading: false,
      action: null,
    };
  }

  if (state.customers.length === 0) {
    return {
      icon: "group_off",
      title: `${state.salesperson?.name || "此業務"}目前尚未負責客戶`,
      description: "完成客戶分配後，負責中的客戶會顯示在此名單。",
      isLoading: false,
      action: null,
    };
  }

  const appliedFilterDescription = getAppliedFilterDescription();
  if (appliedFilterDescription) {
    return {
      icon: "search_off",
      title: "找不到符合目前條件的客戶",
      description: `目前條件為${appliedFilterDescription}。可調整條件，或清除後查看完整客戶名單。`,
      isLoading: false,
      action: "clear-filters",
    };
  }

  return {
    icon: "inbox",
    title: "目前沒有可顯示的客戶資料",
    description: "請確認客戶分配與銷售資料是否完整。",
    isLoading: false,
    action: null,
  };
}

function createCustomerEmptyStateRow() {
  const config = getEmptyStateConfig();
  const tr = document.createElement("tr");
  const td = document.createElement("td");
  td.colSpan = 7;
  td.className = "px-6 py-8";

  const wrapper = document.createElement("div");
  wrapper.className =
    "customer-empty-state flex flex-col items-center justify-center text-center";

  const iconWrapper = document.createElement("div");
  iconWrapper.className = "customer-empty-state-icon mb-4";
  const icon = document.createElement("span");
  icon.className = `material-symbols-outlined text-[26px] ${
    config.isLoading ? "animate-spin" : ""
  }`;
  icon.textContent = config.icon;
  iconWrapper.appendChild(icon);

  const title = document.createElement("p");
  title.className = "font-semibold text-sidebar-bg";
  title.textContent = config.title;

  const description = document.createElement("p");
  description.className =
    "mt-2 max-w-xl font-body-sm text-body-sm text-on-surface-variant";
  description.textContent = config.description;

  wrapper.appendChild(iconWrapper);
  wrapper.appendChild(title);
  wrapper.appendChild(description);

  if (config.action === "clear-filters") {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "erp-btn-secondary is-md mt-5";
    button.dataset.action = "clear-customer-filters";
    button.textContent = "清除搜尋與篩選";
    wrapper.appendChild(button);
  }

  td.appendChild(wrapper);
  tr.appendChild(td);
  return tr;
}

function createRecentActivityCell(customer) {
  const activityCell = document.createElement("td");
  activityCell.className = "py-4 px-5";

  const summary = document.createElement("p");
  summary.className =
    "recent-activity-summary font-body-sm text-body-sm text-on-surface";
  const activitySummary = getDisplayValue(
    customer.latestActivitySummary,
    "尚無摘要",
  );
  summary.textContent = customer.lastContactAt
    ? `${getDisplayValue(customer.latestActivityTypeLabel, "互動紀錄")}｜${activitySummary}`
    : "尚無互動紀錄";

  const activityTime = document.createElement("p");
  activityTime.className =
    "mt-1 font-label-sm text-label-sm text-on-surface-variant";
  activityTime.textContent = customer.lastContactAt
    ? `最近聯絡：${formatDateTime(customer.lastContactAt)}`
    : "尚未建立聯絡時間";

  activityCell.appendChild(summary);
  activityCell.appendChild(activityTime);
  return activityCell;
}

function createFollowUpCell(customer) {
  const cell = document.createElement("td");
  cell.className = "py-4 px-5";

  const badge = document.createElement("span");
  const definition =
    FOLLOW_UP_STATUS_DEFINITIONS[customer.followUpStatusCode] ||
    FOLLOW_UP_STATUS_DEFINITIONS.unplanned;
  badge.className = `follow-up-status-badge ${definition.badgeClass}`;

  const badgeIcon = document.createElement("span");
  badgeIcon.className = "material-symbols-outlined text-[15px]";
  badgeIcon.textContent = customer.isOverdue
    ? "warning"
    : customer.nextFollowUpAt
      ? "event"
      : "event_busy";
  const badgeText = document.createElement("span");
  badgeText.textContent = definition.label;
  badge.appendChild(badgeIcon);
  badge.appendChild(badgeText);
  cell.appendChild(badge);

  const schedule = document.createElement("p");
  schedule.className = customer.isOverdue
    ? "follow-up-meta font-semibold text-error"
    : "follow-up-meta";
  schedule.textContent = customer.nextFollowUpAt
    ? formatDateTime(customer.nextFollowUpAt)
    : "尚未建立下一次追蹤";
  cell.appendChild(schedule);

  if (customer.currentFollowUp) {
    const purpose = document.createElement("p");
    purpose.className = "follow-up-meta recent-activity-summary";
    purpose.textContent = `${getDisplayValue(
      customer.followUpTypeLabel,
      "一般追蹤",
    )}｜${getDisplayValue(customer.followUpPurpose, "未填寫目的")}`;
    cell.appendChild(purpose);
  }

  return cell;
}

function getTotalPages() {
  return Math.max(
    1,
    Math.ceil(state.filteredCustomers.length / state.rowsPerPage),
  );
}

function getPaginationItems(totalPages, currentPage) {
  if (totalPages <= 7) {
    return Array.from({ length: totalPages }, (_, index) => index + 1);
  }

  const items = [1];
  const rangeStart = Math.max(2, currentPage - 1);
  const rangeEnd = Math.min(totalPages - 1, currentPage + 1);

  if (rangeStart > 2) {
    items.push("ellipsis-start");
  }

  for (let page = rangeStart; page <= rangeEnd; page += 1) {
    items.push(page);
  }

  if (rangeEnd < totalPages - 1) {
    items.push("ellipsis-end");
  }

  items.push(totalPages);
  return items;
}

function renderCustomerRows() {
  const tableBody = document.getElementById("customerTableBody");
  if (!tableBody) return;

  const startIndex = (state.currentPage - 1) * state.rowsPerPage;
  const pageRows = state.filteredCustomers.slice(
    startIndex,
    startIndex + state.rowsPerPage,
  );

  tableBody.replaceChildren();

  if (pageRows.length === 0) {
    tableBody.appendChild(createCustomerEmptyStateRow());
    return;
  }

  for (const customer of pageRows) {
    const tr = document.createElement("tr");
    tr.className = "hover:bg-surface-container-lowest transition-colors";

    const customerCell = document.createElement("td");
    customerCell.className =
      "py-4 px-5 font-body-md text-body-md text-sidebar-bg font-medium";
    const nameWrapper = document.createElement("div");
    const nameDiv = document.createElement("div");
    nameDiv.textContent = getDisplayValue(customer.name);
    const idDiv = document.createElement("div");
    idDiv.className = "font-label-sm text-label-sm text-on-surface-variant";
    idDiv.textContent = getDisplayValue(customer.customerId);
    nameWrapper.appendChild(nameDiv);
    nameWrapper.appendChild(idDiv);
    customerCell.appendChild(nameWrapper);

    const contactCell = document.createElement("td");
    contactCell.className = "py-4 px-5";
    const phone = document.createElement("p");
    phone.className = "font-body-sm text-body-sm text-on-surface";
    phone.textContent = getDisplayValue(customer.phone);
    const email = document.createElement("p");
    email.className =
      "mt-1 font-label-sm text-label-sm text-on-surface-variant break-all";
    email.textContent = getDisplayValue(customer.email);
    contactCell.appendChild(phone);
    contactCell.appendChild(email);

    const vehicleCell = document.createElement("td");
    vehicleCell.className =
      "py-4 px-5 font-body-sm text-body-sm text-on-surface";
    vehicleCell.textContent = getDisplayValue(customer.preferredVehicle, "—");

    const stageCell = document.createElement("td");
    stageCell.className = "py-4 px-5 text-center whitespace-nowrap";
    const stageBadge = document.createElement("span");
    stageBadge.className = getStageBadgeClass(customer.stage);
    stageBadge.textContent = buildWorkbenchStageText(customer);
    stageCell.appendChild(stageBadge);

    const activityCell = createRecentActivityCell(customer);
    const followUpCell = createFollowUpCell(customer);

    const actionCell = document.createElement("td");
    actionCell.className = "py-4 px-5 text-right";
    const actionWrapper = document.createElement("div");
    actionWrapper.className = "erp-table-actions";
    const followUpButton = document.createElement("button");
    followUpButton.type = "button";
    followUpButton.className = customer.currentFollowUp
      ? "erp-btn-sm is-secondary"
      : "erp-btn-sm is-primary";
    followUpButton.dataset.action = "manage-follow-up";
    followUpButton.dataset.customerId = customer.customerId;
    followUpButton.textContent = customer.currentFollowUp
      ? "管理追蹤"
      : "安排追蹤";

    const detailButton = document.createElement("button");
    detailButton.type = "button";
    detailButton.className = "erp-btn-sm is-secondary";
    detailButton.dataset.action = "open-customer-detail";
    detailButton.dataset.customerId = customer.customerId;
    detailButton.textContent = "查看";

    actionWrapper.appendChild(followUpButton);
    actionWrapper.appendChild(detailButton);
    actionCell.appendChild(actionWrapper);

    tr.appendChild(customerCell);
    tr.appendChild(contactCell);
    tr.appendChild(vehicleCell);
    tr.appendChild(stageCell);
    tr.appendChild(activityCell);
    tr.appendChild(followUpCell);
    tr.appendChild(actionCell);
    tableBody.appendChild(tr);
  }
}

function renderPagination() {
  const pagination = document.getElementById("pagination");
  if (!pagination) return;

  const totalRows = state.filteredCustomers.length;
  const totalPages = getTotalPages();
  const shouldHide =
    state.isLoading ||
    Boolean(state.loadError) ||
    !state.hasValidSalesperson ||
    totalRows === 0 ||
    totalPages <= 1;

  pagination.replaceChildren();
  pagination.classList.toggle("hidden", shouldHide);
  if (shouldHide) return;

  const createNavButton = (label, page, disabled, ariaLabel) => {
    const button = document.createElement("button");
    button.type = "button";
    button.className = `p-1.5 rounded border border-surface-border erp-page ${
      disabled
        ? "text-outline opacity-50 cursor-not-allowed"
        : "text-sidebar-bg hover:bg-surface-container"
    }`;
    button.disabled = disabled;
    button.dataset.page = String(page);
    button.setAttribute("aria-label", ariaLabel);
    const icon = document.createElement("span");
    icon.className = "material-symbols-outlined text-[18px]";
    icon.textContent = label;
    button.appendChild(icon);
    return button;
  };

  pagination.appendChild(
    createNavButton(
      "chevron_left",
      state.currentPage - 1,
      state.currentPage <= 1,
      "上一頁",
    ),
  );

  for (const item of getPaginationItems(totalPages, state.currentPage)) {
    if (typeof item !== "number") {
      const ellipsis = document.createElement("span");
      ellipsis.className = "px-1.5 py-1.5 text-on-surface-variant select-none";
      ellipsis.textContent = "…";
      ellipsis.setAttribute("aria-hidden", "true");
      pagination.appendChild(ellipsis);
      continue;
    }

    const button = document.createElement("button");
    button.type = "button";
    button.dataset.page = String(item);
    button.className =
      item === state.currentPage
        ? "min-w-8 px-2.5 py-1.5 rounded transition-colors font-label-sm erp-page bg-sidebar-bg text-surface-bright"
        : "min-w-8 px-2.5 py-1.5 rounded transition-colors font-label-sm erp-page border border-surface-border text-sidebar-bg hover:bg-surface-container";
    button.textContent = String(item);
    button.setAttribute("aria-label", `前往第 ${item} 頁`);
    if (item === state.currentPage) {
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

function renderResultCount() {
  const resultCount = document.getElementById("resultCount");
  if (!resultCount) return;

  if (state.isLoading) {
    resultCount.textContent = "資料載入中…";
    return;
  }

  if (state.loadError) {
    resultCount.textContent = "資料載入失敗";
    return;
  }

  const total = state.filteredCustomers.length;
  if (total === 0) {
    if (state.hasValidSalesperson && state.customers.length === 0) {
      resultCount.textContent = "目前沒有負責中的客戶";
    } else if (state.hasValidSalesperson) {
      const description = getAppliedFilterDescription();
      resultCount.textContent = description
        ? `0 筆結果｜${description}`
        : "目前沒有符合條件的資料";
    } else {
      resultCount.textContent = "找不到指定業務資料";
    }
    return;
  }

  const start = (state.currentPage - 1) * state.rowsPerPage + 1;
  const end = Math.min(start + state.rowsPerPage - 1, total);
  resultCount.textContent = `顯示 ${start}–${end} 筆，共 ${total} 筆｜第 ${state.currentPage}/${getTotalPages()} 頁`;
}

function renderRowsPerPageControl() {
  const select = document.getElementById("rowsPerPageSelect");
  if (!select) return;

  select.value = String(state.rowsPerPage);
  select.disabled =
    state.isLoading || Boolean(state.loadError) || !state.hasValidSalesperson;
}

function renderCustomerTable() {
  const totalPages = getTotalPages();
  if (state.currentPage > totalPages) {
    state.currentPage = totalPages;
  }
  if (state.currentPage < 1) {
    state.currentPage = 1;
  }

  renderCustomerRows();
  renderPagination();
  renderResultCount();
  renderRowsPerPageControl();
}

function applyFilters() {
  if (!state.hasValidSalesperson) {
    state.filteredCustomers = [];
    state.currentPage = 1;
    renderCustomerTable();
    return;
  }

  const keyword = toSafeLowerCase(state.searchKeyword.trim());
  const selectedStage = WORKBENCH_STAGE_FILTER_CODE_SET.has(state.stage)
    ? state.stage
    : "";
  const selectedFollowUpStatus = FOLLOW_UP_FILTER_CODE_SET.has(
    state.followUpStatus,
  )
    ? state.followUpStatus
    : "";
  const selectedKpiFilter = KPI_FILTER_CODE_SET.has(state.kpiFilter)
    ? state.kpiFilter
    : "";

  state.filteredCustomers = state.customers.filter((customer) => {
    const stageLabel = buildWorkbenchStageText(customer);
    const searchableText = [
      customer.customerId,
      customer.name,
      customer.phone,
      customer.email,
      customer.preferredBrand,
      customer.preferredModel,
      customer.preferredVehicle,
      stageLabel,
      customer.latestActivitySummary,
      customer.followUpStatusLabel,
      customer.followUpPurpose,
      customer.followUpTypeLabel,
    ]
      .map((value) => toSafeLowerCase(value))
      .join(" ");

    const matchesKeyword = !keyword || searchableText.includes(keyword);
    const matchesStage =
      !selectedStage ||
      (selectedStage === "contractProcess"
        ? isContractProcessCustomer(customer)
        : customer.opportunityStageCode === selectedStage);
    const matchesFollowUp =
      !selectedFollowUpStatus ||
      customer.followUpStatusCode === selectedFollowUpStatus;
    const matchesKpi =
      !selectedKpiFilter ||
      customerMatchesKpiFilter(customer, selectedKpiFilter);

    return matchesKeyword && matchesStage && matchesFollowUp && matchesKpi;
  });

  state.currentPage = 1;
  renderKpiFilterState();
  renderCustomerTable();

  if (state.customers.length === 0) {
    showEmptySalespersonCustomersState();
    return;
  }

  hideLoadingState();
}

function clearCustomerFilters() {
  const searchInput = document.getElementById("customerSearch");
  const stageFilter = document.getElementById("stageFilter");
  const followUpFilter = document.getElementById("followUpFilter");

  state.searchInputValue = "";
  state.searchKeyword = "";
  state.stage = "";
  state.followUpStatus = "";
  state.kpiFilter = "";
  state.calendarListFilter = "pending";
  state.currentPage = 1;

  if (searchInput) {
    searchInput.value = "";
  }
  if (stageFilter) {
    stageFilter.value = "";
  }
  if (followUpFilter) {
    followUpFilter.value = "";
  }

  applyFilters();
  renderCalendar();
  searchInput?.focus();
}

function changePage(pageNumber) {
  const totalPages = Math.max(
    1,
    Math.ceil(state.filteredCustomers.length / state.rowsPerPage),
  );

  if (pageNumber < 1 || pageNumber > totalPages) {
    return;
  }

  state.currentPage = pageNumber;
  renderCustomerTable();
}

function openCustomerDetail(customerId) {
  const customer = getCustomerById(customerId);
  if (!customer) return;

  state.activeCustomerId = customerId;

  setText("modalCustomerAvatar", getAvatarText(customer.name));
  setText("modalCustomerName", getDisplayValue(customer.name));
  setText("modalCustomerId", getDisplayValue(customer.customerId));
  setText("modalCustomerPhone", getDisplayValue(customer.phone));
  setText("modalCustomerEmail", getDisplayValue(customer.email));
  setText(
    "modalPreferredVehicle",
    getDisplayValue(customer.preferredVehicle, "—"),
  );
  setText(
    "modalCustomerBudget",
    formatBudgetRange(customer.budgetMin, customer.budgetMax),
  );
  setText(
    "modalCustomerSource",
    getDisplayValue(state.sourceLabelMap.get(customer.customerSource), "—"),
  );
  setText(
    "modalSalespersonName",
    getDisplayValue(state.salesperson?.name, "—"),
  );
  setText(
    "modalLastContact",
    formatDateTimeOrFallback(customer.lastContactAt, "尚無聯絡紀錄"),
  );
  setText(
    "modalNextFollowUp",
    customer.nextFollowUpAt
      ? `${customer.followUpStatusLabel}｜${formatDateTime(customer.nextFollowUpAt)}`
      : "尚未安排追蹤",
  );
  setText(
    "modalManageFollowUpButton",
    customer.currentFollowUp ? "管理追蹤" : "安排追蹤",
  );

  const amountToShow =
    typeof customer.quotedAmount === "number"
      ? customer.quotedAmount
      : customer.expectedAmount;
  const opportunityText = customer.opportunityId
    ? [
        `商機編號：${customer.opportunityId}`,
        `狀態：${buildOpportunityStatusText(customer.opportunityStatus)}`,
        `金額：${formatCurrency(amountToShow)}`,
      ].join("｜")
    : "尚無商機";

  setText("modalOrderStatus", opportunityText);
  const latestActivityText = customer.lastContactAt
    ? `${getDisplayValue(customer.latestActivityTypeLabel, "互動紀錄")}｜${getDisplayValue(
        customer.latestActivitySummary,
        "尚無摘要",
      )}`
    : "尚無聯絡紀錄";
  const noteText = getDisplayValue(customer.note, "—");
  setText(
    "modalCustomerNote",
    `最新活動：${latestActivityText}｜備註：${noteText}`,
  );

  const stageElement = document.getElementById("modalCustomerStage");
  stageElement.textContent = buildWorkbenchStageText(customer);
  stageElement.className = getStageBadgeClass(customer.stage);

  configureCustomerStageAdvanceControls(customer);

  const modal = document.getElementById("customerDetailModal");
  modal.classList.add("is-open");
  modal.setAttribute("aria-hidden", "false");
  document.body.classList.add("modal-open");

  void loadActiveCustomerOrderLink(customer);

  window.setTimeout(() => {
    document.getElementById("modalCloseButton").focus();
  }, 0);
}

function openStageAdvanceConfirmModal(customer, nextStageCode) {
  state.pendingStageAdvance = {
    customerId: customer.customerId,
    opportunityId: customer.opportunityId,
    currentStageCode: customer.stage,
    nextStageCode,
  };

  setText("stageAdvanceConfirmCurrent", buildWorkbenchStageText(customer));
  setText("stageAdvanceConfirmNext", buildStageText(nextStageCode));

  const modal = document.getElementById("stageAdvanceConfirmModal");
  modal.classList.add("is-open");
  modal.setAttribute("aria-hidden", "false");

  window.setTimeout(() => {
    document.getElementById("stageAdvanceConfirmSubmitButton")?.focus();
  }, 0);
}

function closeStageAdvanceConfirmModal({ cancelled = false } = {}) {
  const modal = document.getElementById("stageAdvanceConfirmModal");
  modal.classList.remove("is-open");
  modal.setAttribute("aria-hidden", "true");

  if (cancelled) {
    const message = document.getElementById("modalCustomerStageMessage");
    if (message) message.textContent = "已取消本次階段推進。";
  }

  if (!state.isSavingStage) {
    state.pendingStageAdvance = null;
  }
}

function saveActiveCustomerStage() {
  if (state.isSavingStage) return;
  const customer = getCustomerById(state.activeCustomerId);
  if (!customer) return;

  const message = document.getElementById("modalCustomerStageMessage");
  if (customer.stage === "quotationSent" || customer.hasLinkedOrder) {
    message.textContent =
      "報價已送出後不可手動推進；建立或關聯訂單後由系統更新顯示。";
    return;
  }

  const nextStageSelect = document.getElementById("modalNextCustomerStage");
  const selectedStage = nextStageSelect.dataset.nextStageCode || "";
  const expectedNextStage = getNextSalespersonStageCode(customer.stage);

  if (!selectedStage || selectedStage !== expectedNextStage) {
    message.textContent =
      customer.stage === "quotationSent"
        ? "報價已送出後不可手動推進；建立或關聯訂單後由系統更新顯示。"
        : "目前階段不可由業務工作台推進。";
    return;
  }

  openStageAdvanceConfirmModal(customer, selectedStage);
}

async function confirmActiveCustomerStageAdvance() {
  if (state.isSavingStage || !state.pendingStageAdvance) return;

  const pending = { ...state.pendingStageAdvance };
  const customer = getCustomerById(pending.customerId);
  const message = document.getElementById("modalCustomerStageMessage");
  const saveButton = document.getElementById("modalSaveCustomerStageButton");
  const confirmButton = document.getElementById(
    "stageAdvanceConfirmSubmitButton",
  );

  if (customer?.stage === "quotationSent" || customer?.hasLinkedOrder) {
    closeStageAdvanceConfirmModal();
    state.pendingStageAdvance = null;
    message.textContent =
      "報價已送出後不可由工作台手動推進，未送出階段更新請求。";
    return;
  }

  if (
    !customer ||
    customer.opportunityId !== pending.opportunityId ||
    customer.stage !== pending.currentStageCode ||
    getNextSalespersonStageCode(customer.stage) !== pending.nextStageCode
  ) {
    closeStageAdvanceConfirmModal();
    state.pendingStageAdvance = null;
    message.textContent = "客戶階段資料已變更，請重新確認後再推進。";
    return;
  }

  state.isSavingStage = true;
  saveButton.disabled = true;
  saveButton.textContent = "推進中…";
  confirmButton.disabled = true;
  confirmButton.textContent = "推進中…";
  message.textContent = "";

  try {
    const endpoint = customer.opportunityId
      ? `/api/sales/opportunities/${encodeURIComponent(customer.opportunityId)}/stage`
      : `/api/sales/opportunities/customers/${encodeURIComponent(customer.customerId)}/stage`;
    const updatedOpportunity = await requestJson(
      endpoint,
      {
        method: customer.opportunityId ? "PATCH" : "POST",
        body: JSON.stringify({
          salespersonId: state.salespersonId,
          stage: pending.nextStageCode,
        }),
      },
    );

    closeStageAdvanceConfirmModal();
    state.pendingStageAdvance = null;
    const localOpportunity = state.opportunities.find(
      (item) => item.opportunityId === updatedOpportunity?.opportunityId,
    );
    if (localOpportunity) {
      localOpportunity.stage = updatedOpportunity.stage;
      localOpportunity.status = updatedOpportunity.status;
    } else if (updatedOpportunity?.opportunityId) {
      state.opportunities.push({
        opportunityId: updatedOpportunity.opportunityId,
        customerId: updatedOpportunity.customerId,
        ownerSalespersonId: updatedOpportunity.salespersonId,
        stage: updatedOpportunity.stage,
        status: updatedOpportunity.status,
        expectedAmount: updatedOpportunity.expectedAmount,
        quotedAmount: updatedOpportunity.quotedAmount,
      });
    }
    rebuildCustomerViewModels();
    applyFilters();
    const refreshedCustomer = getCustomerById(customer.customerId);
    if (refreshedCustomer) {
      state.activeCustomerId = refreshedCustomer.customerId;
      openCustomerDetail(refreshedCustomer.customerId);
      document.getElementById("modalCustomerStageMessage").textContent =
        "銷售階段已更新";
    }
    showCustomerToast(
      `已推進至「${buildStageText(updatedOpportunity.stage)}」。`,
      "success",
    );
    try {
      await reloadWorkspaceData();
    } catch (reloadError) {
      console.warn("階段已更新，但重新讀取工作台資料失敗", reloadError);
      showCustomerToast(
        "階段已成功更新，但部分工作台資料尚未重新整理。",
        "warning",
      );
    }
  } catch (error) {
    console.error("更新銷售階段失敗", error);
    message.textContent = getApiErrorMessage(
      error,
      "更新失敗，請稍後再試。",
    );
    showCustomerToast(message.textContent, "error", {
      title: "階段推進失敗",
    });
  } finally {
    state.isSavingStage = false;
    confirmButton.disabled = false;
    confirmButton.textContent = "確認推進";
    const activeCustomer = getCustomerById(state.activeCustomerId);
    if (activeCustomer) {
      configureCustomerStageAdvanceControls(activeCustomer);
    } else {
      saveButton.disabled = true;
      saveButton.textContent = "確認推進";
    }
  }
}

function setOrderLinkControlsVisible(visible) {
  const controls = document.getElementById(
    "modalOpportunityOrderLinkControls",
  );
  controls.classList.toggle("hidden", !visible);
  controls.classList.toggle("flex", visible);
}

function resetOrderLinkPanel() {
  setText("modalOpportunityOrderLinkStatus", "正在讀取訂單關聯…");
  setText("modalOpportunityOrderLinkMessage", "");
  const select = document.getElementById("modalEligibleOrderSelect");
  select.innerHTML = '<option value="">請選擇可綁定訂單</option>';
  select.disabled = false;
  const button = document.getElementById("modalLinkOrderButton");
  button.disabled = false;
  button.textContent = "綁定訂單";
  const viewOrderButton = document.getElementById(
    "modalViewLinkedOrderButton",
  );
  viewOrderButton.classList.add("hidden");
  viewOrderButton.removeAttribute("href");
  setOrderLinkControlsVisible(false);
}

function buildOrderStatusText(status) {
  const normalized = String(status || "").trim().toUpperCase();
  const labels = {
    PENDING: "待處理",
    COMPLETED: "已完成",
    CANCELLED: "已取消",
  };
  return labels[normalized] || normalized || "未知狀態";
}

function buildSignatureStatusText(link) {
  if (link?.fullySigned) return "雙方已簽署";
  if (link?.customerSigned && !link?.saleSigned) return "待業務簽署";
  if (!link?.customerSigned && link?.saleSigned) return "待客戶簽署";
  return "等待雙方簽署";
}

async function loadActiveCustomerOrderLink(customer) {
  resetOrderLinkPanel();

  if (!customer?.opportunityId) {
    setText("modalOpportunityOrderLinkStatus", "此客戶尚無銷售商機");
    return;
  }

  const requestedCustomerId = customer.customerId;
  const opportunityId = customer.opportunityId;
  const salespersonId = state.salespersonId;
  const linkBase = `/api/sales/opportunities/${encodeURIComponent(
    opportunityId,
  )}`;

  try {
    const link = await requestJson(
      `${linkBase}/order-link?salespersonId=${encodeURIComponent(
        salespersonId,
      )}`,
    );

    if (state.activeCustomerId !== requestedCustomerId) return;

    if (link) {
      customer.hasLinkedOrder = true;
      customer.linkedOrderId = link.orderId;
      const stageElement = document.getElementById("modalCustomerStage");
      stageElement.textContent = buildWorkbenchStageText(customer);
      stageElement.className = getStageBadgeClass(
        customer.stage === "quotationSent" ? "contractSigned" : customer.stage,
      );
      configureCustomerStageAdvanceControls(customer);
      applyFilters();
      setText(
        "modalOpportunityOrderLinkStatus",
        [
          `訂單：${link.orderId}`,
          `訂單狀態：${buildOrderStatusText(link.orderStatus)}`,
          `合約狀態：${buildSignatureStatusText(link)}`,
        ].join("｜"),
      );
      setText(
        "modalOpportunityOrderLinkMessage",
        link.fullySigned
          ? "雙方已完成簽署；後續成交階段由系統自動維護。"
          : "訂單已建立關聯，工作台目前統一顯示為進入合約程序。",
      );
      const viewOrderButton = document.getElementById(
        "modalViewLinkedOrderButton",
      );
      viewOrderButton.href =
        `/pages/order-management/order-pdf-preview.html?orderId=${encodeURIComponent(link.orderId)}`;
      viewOrderButton.classList.remove("hidden");
      return;
    }

    if (customer.opportunityStatus !== "open") {
      setText("modalOpportunityOrderLinkStatus", "已關閉的商機不可綁定訂單");
      return;
    }

    if (customer.stage !== "quotationSent") {
      setText(
        "modalOpportunityOrderLinkStatus",
        customer.stage === "contractSigned"
          ? "此商機已進入合約程序；既有資料未建立訂單關聯"
          : customer.stage === "dealCompleted"
            ? "此商機已進入合約程序；既有資料未建立訂單關聯"
            : "商機進入報價已送出後，才可綁定既有訂單",
      );
      return;
    }

    const eligibleOrders = await requestJson(
      `${linkBase}/eligible-orders?salespersonId=${encodeURIComponent(
        salespersonId,
      )}`,
    );

    if (state.activeCustomerId !== requestedCustomerId) return;

    const select = document.getElementById("modalEligibleOrderSelect");
    const orders = Array.isArray(eligibleOrders) ? eligibleOrders : [];
    orders.forEach((order) => {
      const option = document.createElement("option");
      option.value = order.orderId;
      option.textContent = `${order.orderId}｜${buildOrderStatusText(
        order.orderStatus,
      )}｜${formatCurrency(Number(order.totalAmount))}`;
      select.appendChild(option);
    });

    if (orders.length === 0) {
      setText(
        "modalOpportunityOrderLinkStatus",
        "目前沒有符合相同客戶與負責業務的可綁定訂單",
      );
      return;
    }

    setText(
      "modalOpportunityOrderLinkStatus",
      `找到 ${orders.length} 筆可綁定訂單`,
    );
    setText(
      "modalOpportunityOrderLinkMessage",
      "請確認訂單後建立一對一關聯；建立後不可由此工作台解除。",
    );
    setOrderLinkControlsVisible(true);
  } catch (error) {
    if (state.activeCustomerId !== requestedCustomerId) return;
    console.error("讀取訂單關聯失敗", error);
    setText(
      "modalOpportunityOrderLinkStatus",
      getApiErrorMessage(error, "無法讀取訂單關聯，請稍後再試。"),
    );
    setOrderLinkControlsVisible(false);
  }
}

async function linkActiveCustomerOrder() {
  if (state.isLinkingOrder) return;

  const customer = getCustomerById(state.activeCustomerId);
  if (!customer?.opportunityId) {
    setText(
      "modalOpportunityOrderLinkStatus",
      "商機資料尚未完成同步",
    );
    setText(
      "modalOpportunityOrderLinkMessage",
      "請重新整理工作台後再試；若問題持續發生，請確認客戶分配是否已成功儲存。",
    );
    return;
  }

  const select = document.getElementById("modalEligibleOrderSelect");
  const button = document.getElementById("modalLinkOrderButton");
  const message = document.getElementById(
    "modalOpportunityOrderLinkMessage",
  );
  const orderId = String(select.value || "").trim();

  if (!orderId) {
    message.textContent = "請先選擇要綁定的訂單";
    return;
  }

  state.isLinkingOrder = true;
  select.disabled = true;
  button.disabled = true;
  button.textContent = "綁定中…";
  message.textContent = "";

  try {
    await requestJson(
      `/api/sales/opportunities/${encodeURIComponent(
        customer.opportunityId,
      )}/order-link`,
      {
        method: "POST",
        body: JSON.stringify({
          orderId,
          salespersonId: state.salespersonId,
        }),
      },
    );

    await reloadWorkspaceData();
    const refreshedCustomer = getCustomerById(customer.customerId);
    if (refreshedCustomer) {
      state.activeCustomerId = refreshedCustomer.customerId;
      openCustomerDetail(refreshedCustomer.customerId);
    }
    updatePageMessage("銷售商機已成功綁定訂單。", "info");
  } catch (error) {
    console.error("綁定訂單失敗", error);
    message.textContent = getApiErrorMessage(
      error,
      "綁定失敗，請稍後再試。",
    );
    select.disabled = false;
    button.disabled = false;
    button.textContent = "綁定訂單";
  } finally {
    state.isLinkingOrder = false;
  }
}

function closeCustomerDetail() {
  const modal = document.getElementById("customerDetailModal");
  modal.classList.remove("is-open");
  modal.setAttribute("aria-hidden", "true");
  syncBodyModalState();
  state.activeCustomerId = null;
}

function escapeCsvValue(value) {
  return `"${String(value ?? "")
    .replace(/"/g, '""')
    .replace(/\r?\n/g, " ")}"`;
}

function exportFilteredCustomers() {
  if (state.filteredCustomers.length === 0) {
    showCustomerToast("目前沒有可匯出的客戶資料。", "warning");
    return;
  }

  const headers = [
    "客戶編號",
    "客戶姓名",
    "聯絡電話",
    "電子郵件",
    "偏好品牌",
    "偏好車型",
    "購車預算下限",
    "購車預算上限",
    "客戶來源",
    "商機編號",
    "銷售階段",
    "商機狀態",
    "預估金額",
    "報價金額",
    "最後聯絡時間",
    "下次追蹤時間",
    "追蹤狀態",
    "追蹤方式",
    "追蹤目的",
    "最新活動摘要",
    "備註",
    "負責業務",
  ];

  const rows = state.filteredCustomers.map((customer) => [
    customer.customerId,
    customer.name,
    customer.phone,
    customer.email ?? "",
    customer.preferredBrand,
    customer.preferredModel,
    customer.budgetMin ?? "",
    customer.budgetMax ?? "",
    state.sourceLabelMap.get(customer.customerSource) ||
      customer.customerSource,
    customer.opportunityId ?? "",
    buildWorkbenchStageText(customer),
    buildOpportunityStatusText(customer.opportunityStatus),
    customer.expectedAmount ?? "",
    customer.quotedAmount ?? "",
    formatCsvDateTime(customer.lastContactAt),
    formatCsvDateTime(customer.nextFollowUpAt),
    customer.followUpStatusLabel,
    customer.followUpTypeLabel || "",
    customer.followUpPurpose || "",
    customer.latestActivitySummary || "",
    customer.note || "",
    state.salesperson?.name || "",
  ]);

  const csvContent = [headers, ...rows]
    .map((row) => row.map(escapeCsvValue).join(","))
    .join("\n");
  const blob = new Blob(["\uFEFF" + csvContent], {
    type: "text/csv;charset=utf-8;",
  });
  const downloadUrl = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = downloadUrl;
  link.download = `${state.salespersonId || "unknown"}-${state.salesperson?.name || "sales"}-客戶管理.csv`;
  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(downloadUrl);
}

function syncBodyModalState() {
  const hasOpenModal = Boolean(
    document.querySelector(".erp-modal-shell.is-open"),
  );
  document.body.classList.toggle("modal-open", hasOpenModal);
}

function getFollowUpFormSnapshot() {
  const form = document.getElementById("followUpForm");
  if (!form) return "";
  const formData = new FormData(form);
  return JSON.stringify(Object.fromEntries(formData.entries()));
}

function isFollowUpFormDirty() {
  return getFollowUpFormSnapshot() !== state.followUpFormSnapshot;
}

function getActiveFollowUpById(followUpId) {
  return state.followUps.find((item) => item.followUpId === followUpId) || null;
}

function populateFollowUpCustomerSelect(
  selectedCustomerId = "",
  allowSelection = false,
) {
  const select = document.getElementById("followUpCustomerSelect");
  const help = document.getElementById("followUpCustomerHelp");
  if (!select) return;

  select.replaceChildren();
  const placeholder = document.createElement("option");
  placeholder.value = "";
  placeholder.textContent = "請選擇客戶";
  select.appendChild(placeholder);

  [...state.customers]
    .sort((a, b) => a.customerId.localeCompare(b.customerId, "zh-TW"))
    .forEach((customer) => {
      const option = document.createElement("option");
      option.value = customer.customerId;
      option.textContent = `${customer.name}｜${customer.customerId}｜${buildWorkbenchStageText(customer)}`;
      select.appendChild(option);
    });

  select.value = selectedCustomerId || "";
  select.disabled = !allowSelection;
  if (help) {
    help.textContent = allowSelection
      ? "請選擇本次要安排追蹤的客戶。"
      : "此追蹤已綁定指定客戶；若需改變客戶，請取消後重新建立。";
  }
}

function openFollowUpModal(
  customerId,
  {
    mode = "manage",
    presetDate = null,
    allowCustomerSelection = false,
    followUpId = null,
  } = {},
) {
  setFollowUpMutationPending(false);
  const requestedFollowUp = followUpId
    ? getActiveFollowUpById(followUpId)
    : null;
  const resolvedCustomerId =
    customerId || requestedFollowUp?.customerId || null;
  const customer = resolvedCustomerId
    ? getCustomerById(resolvedCustomerId)
    : null;

  if (!customer && !allowCustomerSelection) return;

  state.activeCustomerId = customer?.customerId || null;
  const followUp = requestedFollowUp || customer?.currentFollowUp || null;
  state.activeFollowUpId = followUp?.followUpId || null;

  const now = new Date();
  const defaultDate = presetDate
    ? new Date(presetDate)
    : new Date(now.getTime() + 24 * 60 * 60 * 1000);
  defaultDate.setHours(10, 0, 0, 0);

  const isQuickCompleteMode = mode === "complete" && Boolean(followUp);
  const isRescheduleMode = mode === "reschedule" && Boolean(followUp);
  const isCalendarCreateMode = allowCustomerSelection && !followUp;

  setText(
    "followUpModalTitle",
    isQuickCompleteMode
      ? "快速完成追蹤"
      : isRescheduleMode
        ? "重新安排追蹤"
        : followUp
          ? "管理追蹤"
          : "安排追蹤",
  );
  setText(
    "followUpCustomerName",
    customer
      ? `${customer.name}｜${customer.customerId}｜${buildWorkbenchStageText(customer)}`
      : "請選擇本次要追蹤的客戶",
  );

  populateFollowUpCustomerSelect(
    customer?.customerId || "",
    isCalendarCreateMode,
  );

  document.getElementById("followUpDate").value = toDateInputValue(
    followUp?.scheduledAt || defaultDate,
  );
  document.getElementById("followUpTime").value = toTimeInputValue(
    followUp?.scheduledAt || defaultDate,
  );
  document.getElementById("followUpType").value =
    followUp?.followUpType || "phoneCall";
  document.getElementById("followUpPriority").value =
    followUp?.priority || "normal";
  document.getElementById("followUpPurpose").value = followUp?.purpose || "";
  document.getElementById("followUpNote").value = followUp?.note || "";
  document.getElementById("followUpResult").value = "";
  document.getElementById("followUpSummary").value = "";

  document
    .getElementById("followUpCompletionFields")
    .classList.toggle("hidden", !followUp);
  document
    .getElementById("followUpCompleteButton")
    .classList.toggle("hidden", !followUp || isRescheduleMode);
  document
    .getElementById("followUpCancelTaskButton")
    .classList.toggle(
      "hidden",
      !followUp || isQuickCompleteMode || isRescheduleMode,
    );

  const saveButton = document.getElementById("followUpSaveButton");
  saveButton.classList.toggle("hidden", isQuickCompleteMode);
  setText(
    "followUpSaveButton",
    isRescheduleMode ? "確認重新安排" : followUp ? "儲存變更" : "儲存安排",
  );

  const modal = document.getElementById("followUpModal");
  modal.classList.add("is-open");
  modal.setAttribute("aria-hidden", "false");
  syncBodyModalState();
  state.followUpFormSnapshot = getFollowUpFormSnapshot();

  window.setTimeout(() => {
    if (isQuickCompleteMode) {
      const completionFields = document.getElementById(
        "followUpCompletionFields",
      );
      completionFields.scrollIntoView({ behavior: "smooth", block: "center" });
      document.getElementById("followUpResult").focus();
      return;
    }

    if (isCalendarCreateMode) {
      document.getElementById("followUpCustomerSelect").focus();
      return;
    }
    document.getElementById("followUpDate").focus();
  }, 0);
}

async function closeFollowUpModal({ force = false } = {}) {
  const modal = document.getElementById("followUpModal");
  if (!modal.classList.contains("is-open")) return true;

  if (!force && isFollowUpFormDirty() && !(await requestWorkspaceConfirmation({
    title: "捨棄尚未儲存的變更？",
    message: "追蹤安排尚未儲存，關閉後本次輸入內容將不會保留。",
    confirmLabel: "捨棄並關閉",
  }))) {
    return false;
  }

  modal.classList.remove("is-open");
  modal.setAttribute("aria-hidden", "true");
  state.activeFollowUpId = null;
  state.activeCustomerId = null;
  state.followUpFormSnapshot = "";
  syncBodyModalState();
  return true;
}

async function saveFollowUpFromForm(event) {
  event.preventDefault();
  if (state.isSavingFollowUp) return;
  const selectedCustomerId =
    document.getElementById("followUpCustomerSelect").value ||
    state.activeCustomerId;
  const customer = getCustomerById(selectedCustomerId);
  if (!customer) {
    showCustomerToast("請先選擇追蹤客戶。", "warning");
    document.getElementById("followUpCustomerSelect").focus();
    return;
  }
  state.activeCustomerId = customer.customerId;

  const form = document.getElementById("followUpForm");
  if (!form.reportValidity()) return;

  const scheduledAt = combineLocalDateTime(
    document.getElementById("followUpDate").value,
    document.getElementById("followUpTime").value,
  );
  if (!scheduledAt) {
    showCustomerToast("請輸入有效的追蹤日期與時間。", "warning");
    return;
  }

  const existingFollowUp = getActiveFollowUpById(state.activeFollowUpId);
  const duplicateScheduledFollowUp = state.followUps.find(
    (item) =>
      item.followUpId !== existingFollowUp?.followUpId &&
      item.customerId === customer.customerId &&
      item.salespersonId === state.salespersonId &&
      item.status === "scheduled",
  );
  if (!existingFollowUp && duplicateScheduledFollowUp) {
    showCustomerToast(
      "此客戶已有進行中的追蹤安排，請從客戶表格或行事曆管理既有排程。",
      "warning",
    );
    return;
  }

  const purpose = document.getElementById("followUpPurpose").value.trim();
  const note = document.getElementById("followUpNote").value.trim();
  const payload = {
    scheduledAt,
    followUpType: document.getElementById("followUpType").value,
    purpose,
    priority: document.getElementById("followUpPriority").value,
    note: note || null,
  };

  setFollowUpMutationPending(true);
  try {
    if (existingFollowUp) {
      await requestJson(
        `${getSalespersonApiBase()}/follow-ups/${encodeURIComponent(existingFollowUp.followUpId)}`,
        {
          method: "PUT",
          body: JSON.stringify(payload),
        },
      );
    } else {
      await requestJson(`${getSalespersonApiBase()}/follow-ups`, {
        method: "POST",
        body: JSON.stringify({
          customerId: customer.customerId,
          opportunityId: customer.opportunityId || null,
          ...payload,
        }),
      });
    }

    await reloadWorkspaceData();
    closeFollowUpModal({ force: true });
    updatePageMessage(
      existingFollowUp ? "追蹤安排已更新。" : "追蹤安排已建立。",
      "info",
    );
  } catch (error) {
    console.error("儲存追蹤安排失敗", error);
    showCustomerToast(
      getApiErrorMessage(
        error,
        existingFollowUp
          ? "更新追蹤安排失敗，請稍後再試。"
          : "建立追蹤安排失敗，請稍後再試。",
      ),
      "error",
    );
  } finally {
    setFollowUpMutationPending(false);
  }
}

async function completeActiveFollowUp() {
  if (state.isSavingFollowUp) return;
  const followUp = getActiveFollowUpById(state.activeFollowUpId);
  if (!followUp) return;

  const result = document.getElementById("followUpResult").value;
  const summary = document.getElementById("followUpSummary").value.trim();
  if (!result) {
    showCustomerToast("請先選擇本次聯絡結果。", "warning");
    document.getElementById("followUpResult").focus();
    return;
  }
  if (!summary) {
    showCustomerToast("請填寫本次聯絡摘要。", "warning");
    document.getElementById("followUpSummary").focus();
    return;
  }

  const followUpNote = document.getElementById("followUpNote").value.trim();
  setFollowUpMutationPending(true);
  try {
    await requestJson(
      `${getSalespersonApiBase()}/follow-ups/${encodeURIComponent(followUp.followUpId)}/complete`,
      {
        method: "PATCH",
        body: JSON.stringify({
          result,
          completionSummary: summary,
          note: followUpNote || null,
        }),
      },
    );
    await reloadWorkspaceData();
    closeFollowUpModal({ force: true });
    updatePageMessage("追蹤已完成，最近互動紀錄已同步更新。", "info");
  } catch (error) {
    console.error("完成追蹤失敗", error);
    showCustomerToast(
      getApiErrorMessage(error, "完成追蹤失敗，請稍後再試。"),
      "error",
    );
  } finally {
    setFollowUpMutationPending(false);
  }
}

async function cancelFollowUpById(followUpId, { confirmFirst = true } = {}) {
  if (state.isSavingFollowUp) return false;
  const followUp = getActiveFollowUpById(followUpId);
  if (!followUp || followUp.status !== "scheduled") return false;
  if (confirmFirst && !(await requestWorkspaceConfirmation({
    title: "取消追蹤安排？",
    message: "取消後，這筆安排將不再列入待追蹤清單。",
    confirmLabel: "確認取消",
  }))) {
    return false;
  }

  setFollowUpMutationPending(true);
  try {
    await requestJson(
      `${getSalespersonApiBase()}/follow-ups/${encodeURIComponent(followUp.followUpId)}/cancel`,
      {
        method: "PATCH",
      },
    );
    await reloadWorkspaceData();
    updatePageMessage("追蹤安排已取消。", "info");
    return true;
  } catch (error) {
    console.error("取消追蹤失敗", error);
    showCustomerToast(
      getApiErrorMessage(error, "取消追蹤安排失敗，請稍後再試。"),
      "error",
    );
    return false;
  } finally {
    setFollowUpMutationPending(false);
  }
}

async function cancelActiveFollowUp() {
  if (!state.activeFollowUpId) return;
  if (!(await cancelFollowUpById(state.activeFollowUpId))) return;
  closeFollowUpModal({ force: true });
}

function openCalendarEventModal(followUpId) {
  const followUp = getActiveFollowUpById(followUpId);
  if (!followUp) return;
  const customer = getCustomerById(followUp.customerId);
  const statusCode = getCalendarStatusCode(followUp);

  state.activeCalendarFollowUpId = followUpId;
  setText("calendarEventModalTitle", followUp.purpose || "追蹤詳情");
  setText(
    "calendarEventCustomer",
    `${customer?.name || followUp.customerId}｜${followUp.customerId}`,
  );
  setText("calendarEventDateTime", formatDateTime(followUp.scheduledAt));
  setText("calendarEventType", getActivityTypeLabel(followUp.followUpType));
  setText("calendarEventPriority", getPriorityLabel(followUp.priority));
  setText("calendarEventStage", buildWorkbenchStageText(customer));
  setText("calendarEventPurpose", followUp.purpose || "未填寫追蹤目的");
  setText("calendarEventNote", followUp.note || "—");

  const status = document.getElementById("calendarEventStatus");
  status.textContent = getCalendarStatusLabel(statusCode);
  status.className = `calendar-status-badge is-${statusCode}`;

  const completionRow = document.getElementById("calendarEventCompletionRow");
  const hasCompletion = followUp.status === "completed";
  completionRow.classList.toggle("hidden", !hasCompletion);
  setText(
    "calendarEventCompletion",
    hasCompletion
      ? `${followUp.result || "已完成"}｜${followUp.completionSummary || "尚無摘要"}`
      : "—",
  );

  const isScheduled = followUp.status === "scheduled";
  document
    .getElementById("calendarEventCompleteButton")
    .classList.toggle("hidden", !isScheduled);
  document
    .getElementById("calendarEventRescheduleButton")
    .classList.toggle("hidden", !isScheduled);
  document
    .getElementById("calendarEventCancelButton")
    .classList.toggle("hidden", !isScheduled);

  const modal = document.getElementById("calendarEventModal");
  modal.classList.add("is-open");
  modal.setAttribute("aria-hidden", "false");
  syncBodyModalState();
}

function closeCalendarEventModal() {
  const modal = document.getElementById("calendarEventModal");
  modal.classList.remove("is-open");
  modal.setAttribute("aria-hidden", "true");
  state.activeCalendarFollowUpId = null;
  syncBodyModalState();
}

function openCalendarEventFollowUpMode(mode) {
  const followUp = getActiveFollowUpById(state.activeCalendarFollowUpId);
  if (!followUp) return;
  closeCalendarEventModal();
  openFollowUpModal(followUp.customerId, {
    mode,
    followUpId: followUp.followUpId,
  });
}

function viewCalendarEventCustomer() {
  const followUp = getActiveFollowUpById(state.activeCalendarFollowUpId);
  if (!followUp) return;
  const customerId = followUp.customerId;
  closeCalendarEventModal();
  openCustomerDetail(customerId);
}

async function cancelCalendarEventFollowUp() {
  const followUpId = state.activeCalendarFollowUpId;
  if (!followUpId) return;
  if (!(await cancelFollowUpById(followUpId))) return;
  closeCalendarEventModal();
}

function goToSalesCenter() {
  window.location.href = buildUrl(ROUTES.salesCenter, {
    from: state.range.from,
    to: state.range.to,
  });
}

function goToSalespersonEdit() {
  if (!state.salespersonId) {
    return;
  }
  window.location.href = buildUrl(ROUTES.salesCenter, {
    mode: "edit",
    id: state.salespersonId,
    from: state.range.from,
    to: state.range.to,
  });
}

function goToCustomerManagement(customerId) {
  window.location.href = buildUrl(ROUTES.customerManagement, {
    customerId,
    salespersonId: state.salespersonId,
  });
}

function bindEvents() {
  const searchForm = document.getElementById("customerSearchForm");
  const searchInput = document.getElementById("customerSearch");
  const rowsPerPageSelect = document.getElementById("rowsPerPageSelect");
  const activityRangeFromInput = document.getElementById("activityRangeFromInput");
  const activityRangeToInput = document.getElementById("activityRangeToInput");
  const activityPageSizeSelect = document.getElementById("activityPageSizeSelect");

  document.getElementById("applyActivityRangeButton")?.addEventListener("click", async () => {
    try {
      const range = buildSalesDateRangeFromInclusiveDates(
        activityRangeFromInput?.value,
        activityRangeToInput?.value,
      );
      state.range = setSalesRangeInUrl(range, { replace: false });
      alignCalendarToAnalysisRange();
      await loadActivityPage(0);
    } catch (error) {
      setText("activityPaginationInfo", error.message || "日期區間無效");
    }
  });
  window.addEventListener("popstate", async () => {
    const range = getSalesRangeFromUrl();
    const rangeChanged =
      range.from !== state.range.from || range.to !== state.range.to;
    state.range = range;
    applyCalendarStateFromUrl({ followRangeWhenMissing: rangeChanged });
    if (activityRangeFromInput) activityRangeFromInput.value = range.from;
    if (activityRangeToInput) activityRangeToInput.value = range.inclusiveTo;
    renderCalendar();
    if (rangeChanged) await loadActivityPage(0);
  });
  activityPageSizeSelect?.addEventListener("change", async (event) => {
    state.activityPageSize = Number(event.target.value) || 10;
    await loadActivityPage(0);
  });
  document.getElementById("activityPreviousButton")?.addEventListener("click", async () => {
    if (state.activityPage > 0) await loadActivityPage(state.activityPage - 1);
  });
  document.getElementById("activityNextButton")?.addEventListener("click", async () => {
    if (state.activityPage + 1 < state.activityTotalPages) {
      await loadActivityPage(state.activityPage + 1);
    }
  });

  searchInput.addEventListener("input", (event) => {
    state.searchInputValue = event.target.value;
  });

  searchForm.addEventListener("submit", (event) => {
    event.preventDefault();
    state.searchInputValue = searchInput.value;
    state.searchKeyword = state.searchInputValue.trim();
    applyFilters();
  });

  document.getElementById("stageFilter").addEventListener("change", (event) => {
    const selectedStage = event.target.value;
    state.stage = WORKBENCH_STAGE_FILTER_CODE_SET.has(selectedStage)
      ? selectedStage
      : "";
    applyFilters();
  });

  document
    .getElementById("followUpFilter")
    .addEventListener("change", (event) => {
      const selectedStatus = event.target.value;
      state.followUpStatus = FOLLOW_UP_FILTER_CODE_SET.has(selectedStatus)
        ? selectedStatus
        : "";
      state.kpiFilter = "";
      applyFilters();
    });

  document
    .getElementById("modalSaveCustomerStageButton")
    .addEventListener("click", saveActiveCustomerStage);

  document
    .getElementById("stageAdvanceConfirmSubmitButton")
    .addEventListener("click", confirmActiveCustomerStageAdvance);

  document
    .querySelectorAll("[data-stage-advance-confirm-close]")
    .forEach((element) => {
      element.addEventListener("click", () => {
        if (state.isSavingStage) return;
        closeStageAdvanceConfirmModal({ cancelled: true });
      });
    });

  document
    .getElementById("modalLinkOrderButton")
    .addEventListener("click", linkActiveCustomerOrder);

  document
    .getElementById("workspaceConfirmSubmitButton")
    .addEventListener("click", () => closeWorkspaceConfirmation(true));
  document
    .querySelectorAll("[data-workspace-confirm-cancel]")
    .forEach((element) => {
      element.addEventListener("click", () => {
        closeWorkspaceConfirmation(false);
      });
    });

  document.querySelectorAll("[data-kpi-filter]").forEach((button) => {
    button.addEventListener("click", () => {
      const requestedFilter = button.dataset.kpiFilter || "";
      if (!KPI_FILTER_CODE_SET.has(requestedFilter)) return;

      const isClearing = state.kpiFilter === requestedFilter;
      state.kpiFilter = isClearing ? "" : requestedFilter;
      state.followUpStatus = "";
      state.calendarView = "list";
      state.calendarListFilter = isClearing ? "pending" : requestedFilter;
      state.calendarAnchorDate = new Date();
      syncCalendarUrl();

      const followUpFilter = document.getElementById("followUpFilter");
      if (followUpFilter) {
        followUpFilter.value = "";
      }

      applyFilters();
      renderCalendar();
    });
  });

  if (rowsPerPageSelect) {
    rowsPerPageSelect.value = String(state.rowsPerPage);
    rowsPerPageSelect.addEventListener("change", (event) => {
      const nextPageSize = Number(event.target.value);
      if (![5, 10, 20].includes(nextPageSize)) {
        event.target.value = String(state.rowsPerPage);
        return;
      }
      state.rowsPerPage = nextPageSize;
      state.currentPage = 1;
      renderCustomerTable();
    });
  }

  document
    .getElementById("exportButton")
    .addEventListener("click", exportFilteredCustomers);

  document.querySelectorAll("[data-modal-close]").forEach((element) => {
    element.addEventListener("click", closeCustomerDetail);
  });

  document
    .getElementById("modalManageFollowUpButton")
    .addEventListener("click", () => {
      if (!state.activeCustomerId) return;
      const customerId = state.activeCustomerId;
      closeCustomerDetail();
      openFollowUpModal(customerId);
    });

  document
    .getElementById("modalOpenCustomerManagementButton")
    .addEventListener("click", () => {
      if (state.activeCustomerId) {
        goToCustomerManagement(state.activeCustomerId);
      }
    });

  document
    .getElementById("breadcrumbSalesCenterButton")
    .addEventListener("click", goToSalesCenter);
  document
    .getElementById("backToSalesListButton")
    .addEventListener("click", goToSalesCenter);
  document
    .getElementById("editSalespersonButton")
    .addEventListener("click", goToSalespersonEdit);

  document
    .getElementById("customerTableBody")
    .addEventListener("click", (event) => {
      const clearButton = event.target.closest(
        "[data-action='clear-customer-filters']",
      );
      if (clearButton) {
        clearCustomerFilters();
        return;
      }

      const followUpTrigger = event.target.closest(
        "[data-action='manage-follow-up']",
      );
      if (followUpTrigger) {
        openFollowUpModal(followUpTrigger.dataset.customerId || "");
        return;
      }

      const trigger = event.target.closest(
        "[data-action='open-customer-detail']",
      );
      if (!trigger) return;
      openCustomerDetail(trigger.dataset.customerId || "");
    });

  document.querySelectorAll("[data-calendar-view]").forEach((button) => {
    button.addEventListener("click", () => {
      setCalendarView(button.dataset.calendarView || "month");
    });
  });

  document
    .getElementById("calendarPreviousButton")
    .addEventListener("click", () => navigateCalendar(-1));
  document
    .getElementById("calendarNextButton")
    .addEventListener("click", () => navigateCalendar(1));
  document
    .getElementById("calendarTodayButton")
    .addEventListener("click", () => {
      state.calendarAnchorDate = new Date();
      syncCalendarUrl();
      renderCalendar();
    });
  document
    .getElementById("calendarAddFollowUpButton")
    .addEventListener("click", () => {
      openCalendarDateForNewFollowUp(toLocalDateKey(state.calendarAnchorDate));
    });

  const calendarViewport = document.getElementById("calendarViewport");
  calendarViewport.addEventListener("click", (event) => {
    const actionTrigger = event.target.closest("[data-action]");
    if (!actionTrigger) return;

    switch (actionTrigger.dataset.action) {
      case "set-calendar-list-filter": {
        const requestedFilter = actionTrigger.dataset.listFilter || "";
        if (!CALENDAR_LIST_FILTER_CODE_SET.has(requestedFilter)) return;
        state.calendarListFilter = requestedFilter;
        state.kpiFilter = KPI_FILTER_CODE_SET.has(requestedFilter)
          ? requestedFilter
          : "";
        state.followUpStatus = "";
        const followUpFilter = document.getElementById("followUpFilter");
        if (followUpFilter) followUpFilter.value = "";
        applyFilters();
        renderCalendar();
        break;
      }
      case "quick-complete-follow-up":
        openFollowUpModal(actionTrigger.dataset.customerId || "", {
          mode: "complete",
        });
        break;
      case "reschedule-follow-up":
        openFollowUpModal(actionTrigger.dataset.customerId || "", {
          mode: "reschedule",
        });
        break;
      case "schedule-follow-up":
        openFollowUpModal(actionTrigger.dataset.customerId || "");
        break;
      case "open-list-customer":
        openCustomerDetail(actionTrigger.dataset.customerId || "");
        break;
      case "open-calendar-event":
        openCalendarEventModal(actionTrigger.dataset.followUpId || "");
        break;
      case "create-follow-up-on-date":
        openCalendarDateForNewFollowUp(actionTrigger.dataset.date || "");
        break;
      default:
        break;
    }
  });
  calendarViewport.addEventListener("keydown", (event) => {
    if (!["Enter", " "].includes(event.key)) return;
    if (event.target.closest("[data-action='open-calendar-event']")) return;
    const dateTrigger = event.target.closest(".calendar-day-cell[data-date]");
    if (!dateTrigger) return;
    event.preventDefault();
    openCalendarDateForNewFollowUp(dateTrigger.dataset.date || "");
  });

  document
    .querySelectorAll("[data-calendar-event-close]")
    .forEach((element) => {
      element.addEventListener("click", closeCalendarEventModal);
    });
  document
    .getElementById("calendarEventViewCustomerButton")
    .addEventListener("click", viewCalendarEventCustomer);
  document
    .getElementById("calendarEventCompleteButton")
    .addEventListener("click", () => openCalendarEventFollowUpMode("complete"));
  document
    .getElementById("calendarEventRescheduleButton")
    .addEventListener("click", () =>
      openCalendarEventFollowUpMode("reschedule"),
    );
  document
    .getElementById("calendarEventCancelButton")
    .addEventListener("click", async () => {
      await cancelCalendarEventFollowUp();
    });

  document
    .getElementById("followUpCustomerSelect")
    .addEventListener("change", (event) => {
      const customer = getCustomerById(event.target.value || "");
      state.activeCustomerId = customer?.customerId || null;
      setText(
        "followUpCustomerName",
        customer
          ? `${customer.name}｜${customer.customerId}｜${buildWorkbenchStageText(customer)}`
          : "請選擇本次要追蹤的客戶",
      );
    });

  document
    .getElementById("followUpForm")
    .addEventListener("submit", saveFollowUpFromForm);
  document
    .getElementById("followUpCompleteButton")
    .addEventListener("click", async () => {
      await completeActiveFollowUp();
    });
  document
    .getElementById("followUpCancelTaskButton")
    .addEventListener("click", async () => {
      await cancelActiveFollowUp();
    });
  document
    .querySelectorAll("[data-follow-up-modal-close]")
    .forEach((element) => {
      element.addEventListener("click", () => closeFollowUpModal());
    });

  document.getElementById("pagination").addEventListener("click", (event) => {
    const button = event.target.closest("button[data-page]");
    if (!button || button.disabled) {
      return;
    }
    const page = Number(button.dataset.page);
    if (!Number.isFinite(page)) {
      return;
    }
    changePage(page);
  });

  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape") {
      const workspaceConfirmModal = document.getElementById(
        "workspaceConfirmModal",
      );
      if (workspaceConfirmModal.classList.contains("is-open")) {
        closeWorkspaceConfirmation(false);
        return;
      }
      const stageAdvanceConfirmModal = document.getElementById(
        "stageAdvanceConfirmModal",
      );
      if (stageAdvanceConfirmModal.classList.contains("is-open")) {
        if (!state.isSavingStage) {
          closeStageAdvanceConfirmModal({ cancelled: true });
        }
        return;
      }
      const calendarEventModal = document.getElementById("calendarEventModal");
      if (calendarEventModal.classList.contains("is-open")) {
        closeCalendarEventModal();
        return;
      }
      const followUpModal = document.getElementById("followUpModal");
      if (followUpModal.classList.contains("is-open")) {
        closeFollowUpModal();
        return;
      }
      const modal = document.getElementById("customerDetailModal");
      if (modal.classList.contains("is-open")) {
        closeCustomerDetail();
      }
    }
  });
}

document.addEventListener("DOMContentLoaded", async () => {
  state.isLoading = true;
  state.loadError = null;
  showLoadingState();
  renderCustomerTable();
  renderCalendar();

  try {
    await initializePageData();
    state.isLoading = false;
    state.loadError = null;
    bindEvents();
    setWorkspaceInteractive(state.hasValidSalesperson);
    applyFilters();
    renderCalendar();

    if (!state.hasValidSalesperson) {
      showInvalidSalespersonState();
    } else if (state.customers.length === 0) {
      showEmptySalespersonCustomersState();
    }
  } catch (error) {
    console.error(error);
    state.isLoading = false;
    state.loadError = error;
    if (error?.status === 404 && error?.loadTarget === "salesperson") {
      state.hasValidSalesperson = false;
      state.filteredCustomers = [];
      resetForInvalidSalesperson();
      updatePageMessage("找不到指定業務資料", "warning");
    } else if (error?.loadTarget === "customers") {
      state.hasValidSalesperson = Boolean(state.salesperson);
      state.assignedCustomers = [];
      state.opportunities = [];
      state.activities = [];
      state.localActivities = [];
      state.followUps = [];
      state.customers = [];
      state.filteredCustomers = [];
      showCustomerLoadError();
      initializeSalespersonContext();
    } else {
      state.hasValidSalesperson = false;
      state.filteredCustomers = [];
      resetForInvalidSalesperson();
      showDataLoadError();
    }
    renderCustomerTable();
    renderCalendar();
    setWorkspaceInteractive(false);
  }
});
