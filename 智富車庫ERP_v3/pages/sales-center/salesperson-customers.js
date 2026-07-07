import {
  getEmployeeById,
  getCustomersByEmployeeId,
  getSalesOpportunities,
  getSalesActivities,
  getSalesDictionaries,
  selectPrimaryOpportunity,
  validateSalesDataIntegrity,
} from "../../assets/js/services/sales-data-service.js";

const ROUTES = Object.freeze({
  salesCenter: "./sales-center.html",
  customerManagement: "../customer-management/customer-management.html",
});

const SALES_STAGE_DEFINITIONS = Object.freeze([
  Object.freeze({ code: "assignedCustomer", label: "已分配客戶", order: 1 }),
  Object.freeze({ code: "requirementConfirmed", label: "需求已確認", order: 2 }),
  Object.freeze({ code: "storeExperienceCompleted", label: "已到店體驗", order: 3 }),
  Object.freeze({ code: "quotationSent", label: "報價已送出", order: 4 }),
  Object.freeze({ code: "contractSigned", label: "合約已簽署", order: 5 }),
  Object.freeze({ code: "dealCompleted", label: "交易已完成", order: 6 }),
]);

const SALES_STAGE_CODE_SET = new Set(
  SALES_STAGE_DEFINITIONS.map((stage) => stage.code),
);

const PAGE_MESSAGE_CLASS =
  "mb-4 rounded-lg border border-surface-border bg-surface-elevated px-4 py-3 font-body-sm text-body-sm text-on-surface-variant";
const PAGE_MESSAGE_HIDDEN_CLASS = "hidden";

const state = {
  salespersonId: null,
  salesperson: null,
  customers: [],
  filteredCustomers: [],
  searchInputValue: "",
  searchKeyword: "",
  stage: "",
  currentPage: 1,
  rowsPerPage: 5,
  activeCustomerId: null,
  hasValidSalesperson: false,
  stageLabelMap: new Map(),
  sourceLabelMap: new Map(),
  opportunityStatusLabelMap: new Map(),
  activityTypeLabelMap: new Map(),
  stageOrderMap: new Map(),
  isLoading: false,
  loadError: null,
};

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
  return String(name ?? "客").trim().charAt(0) || "客";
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
  updatePageMessage("客戶資料載入失敗，請重新整理頁面後再試。", "error");
  setText("resultCount", "資料載入失敗");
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
}) {
  const primaryOpportunity = selectPrimaryOpportunity(opportunities);

  const latestActivity = [...activities].sort((a, b) => {
    const dateA = parseDateTimeOrNull(getActivityDateValue(a));
    const dateB = parseDateTimeOrNull(getActivityDateValue(b));
    return (dateB?.getTime() || 0) - (dateA?.getTime() || 0);
  })[0] || null;

  const stageCode = primaryOpportunity?.stage || null;
  const stageLabel = stageCode ? state.stageLabelMap.get(stageCode) || stageCode : null;
  const stageOrder = stageCode ? (state.stageOrderMap.get(stageCode) ?? null) : null;
  const opportunityStatus = primaryOpportunity?.status || null;
  const now = new Date();
  const nextFollowUpDate = parseDateTimeOrNull(latestActivity?.nextFollowUpAt);
  const isOverdue =
    opportunityStatus === "open" &&
    nextFollowUpDate !== null &&
    nextFollowUpDate.getTime() < now.getTime();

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
    preferredVehicle: `${getDisplayValue(customer.preferredBrand)} ${getDisplayValue(customer.preferredModel)}`.trim(),
    stage: stageCode,
    opportunityStageCode: stageCode,
    opportunityStageLabel: stageLabel,
    opportunityStageOrder: stageOrder,
    opportunityStatus,
    opportunityId: primaryOpportunity?.opportunityId || null,
    expectedAmount: primaryOpportunity?.expectedAmount ?? null,
    quotedAmount: primaryOpportunity?.quotedAmount ?? null,
    lastContactAt: getActivityDateValue(latestActivity),
    nextFollowUpAt: latestActivity?.nextFollowUpAt ?? null,
    isOverdue,
    latestActivityType: latestActivity?.activityType || null,
    latestActivityTypeLabel: latestActivity
      ? getActivityTypeLabel(latestActivity.activityType)
      : null,
    latestActivitySummary: getActivitySummaryValue(latestActivity),
    latestActivityResult: latestActivity?.result || null,
    note: customer.note || "",
  };
}

async function initializePageData() {
  await validateSalesDataIntegrity();

  const [opportunities, activities, dictionaries] = await Promise.all([
    getSalesOpportunities(),
    getSalesActivities(),
    getSalesDictionaries(),
  ]);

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
    (dictionaries.opportunityStatuses || []).map((item) => [item.code, item.label]),
  );
  state.activityTypeLabelMap = new Map(
    (dictionaries.activityTypes || []).map((item) => [item.code, item.label]),
  );
  state.stageOrderMap = new Map(
    normalizedSalesStages.map((item) => [item.code, item.order]),
  );

  populateStageFilterOptions(normalizedSalesStages);

  const params = new URLSearchParams(window.location.search);
  const requestedSalespersonId = params.get("salespersonId");

  if (!requestedSalespersonId) {
    state.hasValidSalesperson = false;
    resetForInvalidSalesperson();
    showInvalidSalespersonState();
    return;
  }

  const salesperson = await getEmployeeById(requestedSalespersonId);

  if (!salesperson) {
    state.hasValidSalesperson = false;
    resetForInvalidSalesperson();
    showInvalidSalespersonState();
    return;
  }

  if (salesperson.employmentStatus !== "active") {
    state.hasValidSalesperson = false;
    resetForInvalidSalesperson();
    updatePageMessage("此業務人員目前無法使用，請返回業務清單。", "warning");
    return;
  }

  state.hasValidSalesperson = true;
  state.salespersonId = requestedSalespersonId;
  state.salesperson = salesperson;

  const assignedCustomers = await getCustomersByEmployeeId(requestedSalespersonId);

  const opportunityMapByCustomer = new Map();
  for (const opportunity of opportunities) {
    const list = opportunityMapByCustomer.get(opportunity.customerId) || [];
    list.push(opportunity);
    opportunityMapByCustomer.set(opportunity.customerId, list);
  }

  const activityMapByCustomer = new Map();
  for (const activity of activities) {
    const list = activityMapByCustomer.get(activity.customerId) || [];
    list.push(activity);
    activityMapByCustomer.set(activity.customerId, list);
  }

  state.customers = assignedCustomers.map((customer) => {
    const customerOpportunities = opportunityMapByCustomer.get(customer.customerId) || [];
    const customerActivities = activityMapByCustomer.get(customer.customerId) || [];

    const ownOpportunities = customerOpportunities.filter(
      (item) => item.ownerEmployeeId === requestedSalespersonId,
    );

    return buildCustomerViewModel({
      customer,
      opportunities: ownOpportunities.length > 0 ? ownOpportunities : customerOpportunities,
      activities: customerActivities,
    });
  });

  state.filteredCustomers = [...state.customers];
  state.currentPage = 1;
  state.activeCustomerId = null;
  state.searchInputValue = "";
  state.searchKeyword = "";
  state.stage = "";
  initializeSalespersonContext();
}

function resetForInvalidSalesperson() {
  state.salespersonId = null;
  state.salesperson = null;
  state.customers = [];
  state.filteredCustomers = [];
  state.searchInputValue = "";
  state.searchKeyword = "";
  state.stage = "";
  state.currentPage = 1;
  state.activeCustomerId = null;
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
  document.title = "找不到指定業務 - 業務客戶名單 | 智富車庫 ERP";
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

  for (const definition of SALES_STAGE_DEFINITIONS) {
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
  setText("pageTitle", `${salesperson.name}的客戶名單`);
  setText("salespersonId", salesperson.employeeCode || salesperson.employeeId);
  setText("salespersonPhone", getDisplayValue(salesperson.phone));
  setText("salespersonEmail", getDisplayValue(salesperson.email));
  setText("tableSalespersonName", salesperson.name);

  document.title = `${salesperson.name}的客戶名單 | 智富車庫 ERP`;
  updateKpis();
}

function updateKpis() {
  if (!state.hasValidSalesperson) {
    setText("totalCustomers", "0");
    setText("newCustomers", "0");
    setText("activeCustomers", "0");
    setText("overdueCustomers", "0");
    return;
  }

  const totalCustomers = state.customers.length;

  // Definition for "new customer": currently assigned customer created within current month.
  const now = new Date();
  const newCustomerCount = state.customers.filter(
    (item) => isCurrentMonth(item.createdAt, now),
  ).length;

  const openCustomerCount = new Set(
    state.customers
      .filter((item) => item.opportunityStatus === "open")
      .map((item) => item.customerId),
  ).size;

  const overdueCustomerCount = new Set(
    state.customers.filter((item) => item.isOverdue).map((item) => item.customerId),
  ).size;

  setText("totalCustomers", String(totalCustomers));
  setText("newCustomers", String(newCustomerCount));
  setText("activeCustomers", String(openCustomerCount));
  setText("overdueCustomers", String(overdueCustomerCount));
}

function getCustomerById(customerId) {
  return (
    state.customers.find((customer) => customer.customerId === customerId) || null
  );
}

function buildStageText(stageCode) {
  if (!stageCode) {
    return "尚無商機";
  }
  return state.stageLabelMap.get(stageCode) || stageCode;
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
  const selectedStage = SALES_STAGE_CODE_SET.has(state.stage) ? state.stage : "";

  if (keyword) {
    conditions.push(`關鍵字「${keyword}」`);
  }
  if (selectedStage) {
    conditions.push(`階段「${buildStageText(selectedStage)}」`);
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
      description: "請重新整理頁面後再試；若問題持續發生，請檢查資料來源與瀏覽器主控台。",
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

  const keyword = state.searchKeyword.trim();
  const selectedStage = SALES_STAGE_CODE_SET.has(state.stage) ? state.stage : "";

  if (keyword && selectedStage) {
    return {
      icon: "search_off",
      title: "找不到同時符合兩項條件的客戶",
      description: `目前條件為關鍵字「${keyword}」與階段「${buildStageText(selectedStage)}」。`,
      isLoading: false,
      action: "clear-filters",
    };
  }

  if (keyword) {
    return {
      icon: "search_off",
      title: `找不到符合「${keyword}」的客戶`,
      description: "可調整搜尋文字，或清除條件查看完整客戶名單。",
      isLoading: false,
      action: "clear-filters",
    };
  }

  if (selectedStage) {
    return {
      icon: "filter_alt_off",
      title: `目前沒有處於「${buildStageText(selectedStage)}」階段的客戶`,
      description: "可改選其他銷售階段，或清除條件查看完整客戶名單。",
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
  td.colSpan = 6;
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

  const nextFollowUp = document.createElement("p");
  nextFollowUp.className = customer.isOverdue
    ? "mt-1 font-label-sm text-label-sm font-semibold text-error"
    : "mt-1 font-label-sm text-label-sm text-on-surface-variant";
  nextFollowUp.textContent = customer.nextFollowUpAt
    ? `${customer.isOverdue ? "追蹤逾期" : "下次追蹤"}：${formatDateTime(
        customer.nextFollowUpAt,
      )}`
    : "下次追蹤：尚未安排";
  activityCell.appendChild(nextFollowUp);

  return activityCell;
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
    vehicleCell.className = "py-4 px-5 font-body-sm text-body-sm text-on-surface";
    vehicleCell.textContent = getDisplayValue(customer.preferredVehicle, "—");

    const stageCell = document.createElement("td");
    stageCell.className = "py-4 px-5 text-center whitespace-nowrap";
    const stageBadge = document.createElement("span");
    stageBadge.className = getStageBadgeClass(customer.stage);
    stageBadge.textContent = buildStageText(customer.stage);
    stageCell.appendChild(stageBadge);

    const activityCell = createRecentActivityCell(customer);

    const actionCell = document.createElement("td");
    actionCell.className = "py-4 px-5 text-right";
    const actionWrapper = document.createElement("div");
    actionWrapper.className = "erp-table-actions";
    const detailButton = document.createElement("button");
    detailButton.type = "button";
    detailButton.className = "erp-btn-sm is-secondary";
    detailButton.dataset.action = "open-customer-detail";
    detailButton.dataset.customerId = customer.customerId;
    detailButton.textContent = "查看客戶";
    actionWrapper.appendChild(detailButton);
    actionCell.appendChild(actionWrapper);

    tr.appendChild(customerCell);
    tr.appendChild(contactCell);
    tr.appendChild(vehicleCell);
    tr.appendChild(stageCell);
    tr.appendChild(activityCell);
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
      ellipsis.className =
        "px-1.5 py-1.5 text-on-surface-variant select-none";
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
  const selectedStage = SALES_STAGE_CODE_SET.has(state.stage) ? state.stage : "";

  state.filteredCustomers = state.customers.filter((customer) => {
    const stageLabel = buildStageText(customer.stage);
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
    ]
      .map((value) => toSafeLowerCase(value))
      .join(" ");

    const matchesKeyword = !keyword || searchableText.includes(keyword);
    const matchesStage =
      !selectedStage || customer.opportunityStageCode === selectedStage;

    return matchesKeyword && matchesStage;
  });

  state.currentPage = 1;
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

  state.searchInputValue = "";
  state.searchKeyword = "";
  state.stage = "";
  state.currentPage = 1;

  if (searchInput) {
    searchInput.value = "";
  }
  if (stageFilter) {
    stageFilter.value = "";
  }

  applyFilters();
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
  setText("modalPreferredVehicle", getDisplayValue(customer.preferredVehicle, "—"));
  setText(
    "modalCustomerBudget",
    formatBudgetRange(customer.budgetMin, customer.budgetMax),
  );
  setText(
    "modalCustomerSource",
    getDisplayValue(state.sourceLabelMap.get(customer.customerSource), "—"),
  );
  setText("modalSalespersonName", getDisplayValue(state.salesperson?.name, "—"));
  setText(
    "modalLastContact",
    formatDateTimeOrFallback(customer.lastContactAt, "尚無聯絡紀錄"),
  );
  setText("modalNextFollowUp", formatDateTime(customer.nextFollowUpAt));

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
  stageElement.textContent = buildStageText(customer.stage);
  stageElement.className = getStageBadgeClass(customer.stage);

  const modal = document.getElementById("customerDetailModal");
  modal.classList.add("is-open");
  modal.setAttribute("aria-hidden", "false");
  document.body.classList.add("modal-open");

  window.setTimeout(() => {
    document.getElementById("modalCloseButton").focus();
  }, 0);
}

function closeCustomerDetail() {
  const modal = document.getElementById("customerDetailModal");
  modal.classList.remove("is-open");
  modal.setAttribute("aria-hidden", "true");
  document.body.classList.remove("modal-open");
  state.activeCustomerId = null;
}

function escapeCsvValue(value) {
  return `"${String(value ?? "").replace(/"/g, '""').replace(/\r?\n/g, " ")}"`;
}

function exportFilteredCustomers() {
  if (state.filteredCustomers.length === 0) {
    window.alert("目前沒有可匯出的客戶資料。");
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
    state.sourceLabelMap.get(customer.customerSource) || customer.customerSource,
    customer.opportunityId ?? "",
    buildStageText(customer.stage),
    buildOpportunityStatusText(customer.opportunityStatus),
    customer.expectedAmount ?? "",
    customer.quotedAmount ?? "",
    formatCsvDateTime(customer.lastContactAt),
    formatCsvDateTime(customer.nextFollowUpAt),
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
  link.download = `${state.salespersonId || "unknown"}-${state.salesperson?.name || "sales"}-客戶名單.csv`;
  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(downloadUrl);
}

function goToSalesCenter() {
  window.location.href = ROUTES.salesCenter;
}

function goToSalespersonEdit() {
  if (!state.salespersonId) {
    return;
  }
  window.location.href = buildUrl(ROUTES.salesCenter, {
    mode: "edit",
    id: state.salespersonId,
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
    state.stage = SALES_STAGE_CODE_SET.has(selectedStage) ? selectedStage : "";
    applyFilters();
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

  document.getElementById("customerTableBody").addEventListener("click", (event) => {
    const clearButton = event.target.closest(
      "[data-action='clear-customer-filters']",
    );
    if (clearButton) {
      clearCustomerFilters();
      return;
    }

    const trigger = event.target.closest("[data-action='open-customer-detail']");
    if (!trigger) return;
    openCustomerDetail(trigger.dataset.customerId || "");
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

  try {
    await initializePageData();
    state.isLoading = false;
    state.loadError = null;
    bindEvents();
    applyFilters();

    if (!state.hasValidSalesperson) {
      showInvalidSalespersonState();
    } else if (state.customers.length === 0) {
      showEmptySalespersonCustomersState();
    }
  } catch (error) {
    console.error(error);
    state.isLoading = false;
    state.loadError = error;
    state.filteredCustomers = [];
    showDataLoadError();
    renderCustomerTable();
  }
});
