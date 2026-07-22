import {
  getSalespersons,
  getSalesPerformanceSummary,
} from "../../assets/js/services/sales-data-service.js";
import {
  buildSalesDateRangeFromInclusiveDates,
  getSalesRangeFromUrl,
  setSalesRangeInUrl,
} from "../../assets/js/utils/sales-period.js";

const SALESPERSON_API_URL =
  "http://localhost:8080/api/sales/salespersons";
const queryParams = new URLSearchParams(window.location.search);
const isDemoMode = queryParams.get("demo") === "1";
const SALES_PROFILE_API_URL = "http://localhost:8080/api/sales/me";

const state = {
  salespersons: [],
  rowViewModels: [],
  salespersonMap: new Map(),
  range: getSalesRangeFromUrl(),
};

const currencyFormatter = new Intl.NumberFormat("zh-TW", {
  maximumFractionDigits: 0,
});

function setText(id, value) {
  const element = document.getElementById(id);
  if (!element) return;
  element.textContent = value;
}

function formatCurrency(value) {
  if (typeof value !== "number" || Number.isNaN(value)) {
    return "—";
  }

  return `NT$ ${currencyFormatter.format(value)}`;
}

function normalizeString(value) {
  return typeof value === "string" ? value.trim() : "";
}

function buildCustomersPageUrl(salespersonId) {
  const today = new Date();
  const params = new URLSearchParams({
    salespersonId,
    from: state.range.from,
    to: state.range.to,
    calendarDate: [
      today.getFullYear(),
      String(today.getMonth() + 1).padStart(2, "0"),
      String(today.getDate()).padStart(2, "0"),
    ].join("-"),
    calendarView: "month",
  });
  if (isDemoMode) params.set("demo", "1");
  return `./salesperson-customers.html?${params.toString()}`;
}

async function requestJson(url, options = {}) {
  const headers = new Headers(options.headers || {});
  headers.set("Accept", "application/json");

  if (options.body && !headers.has("Content-Type")) {
    headers.set("Content-Type", "application/json");
  }

  const response = await fetch(url, {
    ...options,
    headers,
  });

  const responseText = await response.text();
  let responseBody = null;

  if (responseText) {
    try {
      responseBody = JSON.parse(responseText);
    } catch {
      responseBody = responseText;
    }
  }

  if (!response.ok) {
    const message =
      responseBody?.message ||
      responseBody?.detail ||
      responseBody?.error ||
      (typeof responseBody === "string" ? responseBody : null) ||
      `HTTP ${response.status}`;

    throw new Error(message);
  }

  return responseBody;
}

async function redirectSalesUserToOwnWorkspace() {
  const currentUser = window.CurrentUser?.getCurrentUser();
  if (currentUser?.role !== "SALES") return false;

  const profile = await requestJson(SALES_PROFILE_API_URL);
  if (!profile?.salespersonId) {
    throw new Error("登入帳號尚未綁定業務 ID");
  }

  window.location.replace(buildCustomersPageUrl(profile.salespersonId));
  return true;
}

function normalizeSalespersonListItem(item) {
  return {
    salespersonId: item.salespersonId ?? "",
    employeeId: item.employeeId ?? "",
    name: item.employeeName ?? "未命名",
    employmentStatus: item.employmentStatus ?? "",
    phone: item.employeePhone ?? "",
    email: item.employeeEmail ?? "",
    maxActiveOpportunities: item.maxActiveOpportunities ?? 0,
    acceptingAssignments: Boolean(item.acceptingAssignments),
  };
}

function normalizeSalespersonDetail(item) {
  return {
    ...normalizeSalespersonListItem(item),
    positionId: item.positionId ?? null,
    note: item.note ?? "",
    createdAt: item.createdAt ?? null,
    updatedAt: item.updatedAt ?? null,
  };
}

async function getSalespersonsFromApi() {
  const data = await requestJson(SALESPERSON_API_URL, {
    method: "GET",
  });

  if (!Array.isArray(data)) {
    throw new Error("業務人員 API 回傳格式不正確");
  }

  return data.map(normalizeSalespersonListItem);
}

async function getSalespersonDetailFromApi(salespersonId) {
  if (!salespersonId) {
    throw new Error("缺少業務編號");
  }

  const data = await requestJson(
    `${SALESPERSON_API_URL}/${encodeURIComponent(salespersonId)}`,
    {
      method: "GET",
    },
  );

  return normalizeSalespersonDetail(data);
}

async function createSalesperson(payload) {
  const data = await requestJson(SALESPERSON_API_URL, {
    method: "POST",
    body: JSON.stringify(payload),
  });

  return normalizeSalespersonDetail(data);
}

async function updateSalesperson(salespersonId, payload) {
  const data = await requestJson(
    `${SALESPERSON_API_URL}/${encodeURIComponent(salespersonId)}`,
    {
      method: "PUT",
      body: JSON.stringify(payload),
    },
  );

  return normalizeSalespersonDetail(data);
}

async function updateAssignmentStatus(
  salespersonId,
  acceptingAssignments,
) {
  const data = await requestJson(
    `${SALESPERSON_API_URL}/${encodeURIComponent(
      salespersonId,
    )}/assignment-status`,
    {
      method: "PATCH",
      body: JSON.stringify({
        acceptingAssignments,
      }),
    },
  );

  return normalizeSalespersonDetail(data);
}

function buildSalespersonRowViewModel(salesperson, summary) {
  return {
    salespersonId: salesperson.salespersonId,
    employeeId: salesperson.employeeId,
    name: salesperson.name,
    employmentStatus: salesperson.employmentStatus,
    maxActiveOpportunities: salesperson.maxActiveOpportunities,
    acceptingAssignments: salesperson.acceptingAssignments,
    currentCustomerCount:
      summary?.periodAssignedCustomerCount ?? summary?.currentCustomerCount ?? 0,
    monthlyWonOpportunityCount: summary?.monthlyWonOpportunityCount ?? 0,
    monthlyWonOpportunityAmount: summary?.monthlyWonOpportunityAmount ?? 0,
  };
}

function normalizeDemoSalesperson(item) {
  return {
    salespersonId: item.salespersonId ?? "",
    employeeId: item.employeeId ?? "",
    name: item.name ?? "未命名",
    employmentStatus: item.employmentStatus ?? "",
    phone: item.phone ?? "",
    email: item.email ?? "",
    maxActiveOpportunities: item.maxActiveOpportunities ?? 0,
    acceptingAssignments: Boolean(item.acceptingAssignments),
    note: item.note ?? "",
  };
}

async function getSalespersonsForCurrentMode() {
  if (!isDemoMode) return getSalespersonsFromApi();
  const data = await getSalespersons();
  return data.map(normalizeDemoSalesperson);
}

function blockDemoWriteAction() {
  if (!isDemoMode) return false;
  window.alert("JSON Demo 模式僅供資料瀏覽；請移除 ?demo=1 後使用 API 寫入功能。");
  return true;
}

function buildSalespersonRowViewModels(salespersons, performanceSummary) {
  const summaryMap = new Map(
    (performanceSummary.salespersons || []).map((summary) => [
      summary.salespersonId,
      summary,
    ]),
  );

  return salespersons.map((salesperson) =>
    buildSalespersonRowViewModel(
      salesperson,
      summaryMap.get(salesperson.salespersonId),
    ),
  );
}

async function getSalesCenterSummarySafely(range) {
  try {
    return await getSalesPerformanceSummary(range);
  } catch (error) {
    console.warn("無法取得業務中心 KPI 摘要：", error);

    return {
      period: null,
      from: range.from,
      to: range.to,
      loadError: error,
      summary: {
        totalSalespersonCount: 0,
        monthlyWonOpportunityCount: 0,
        monthlyWonOpportunityAmount: 0,
        monthlyTotalCommission: null,
      },
      salespersons: [],
    };
  }
}

function updatePeriodPresentation() {
  const fromInput = document.getElementById("salesRangeFromInput");
  const toInput = document.getElementById("salesRangeToInput");
  if (fromInput) fromInput.value = state.range.from;
  if (toInput) toInput.value = state.range.inclusiveTo;
  setText("wonOpportunityKpiTitle", "成交商機");
  setText("wonAmountKpiTitle", "成交金額");
}

async function refreshPerformanceSummary() {
  const applyButton = document.getElementById("applySalesRangeButton");
  if (applyButton) applyButton.disabled = true;
  setText("salesPeriodStatus", "正在載入所選期間績效……");

  const performanceSummary = await getSalesCenterSummarySafely(state.range);
  state.rowViewModels = buildSalespersonRowViewModels(
    state.salespersons,
    performanceSummary,
  );
  updateSalesCenterKpis(performanceSummary.summary, state.salespersons);
  renderSalespersonRows();

  setText(
    "salesPeriodStatus",
    performanceSummary.loadError
      ? `載入失敗：${performanceSummary.loadError.message || "請稍後再試"}`
      : `${state.range.label} 統計已更新`,
  );
  if (applyButton) applyButton.disabled = false;
}

function updateSalesCenterKpis(summary, salespersons = []) {
  const assignableSalespersonCount = Array.isArray(salespersons)
    ? salespersons.filter(
        (salesperson) => salesperson.acceptingAssignments,
      ).length
    : 0;

  setText(
    "totalSalespersonsKpi",
    String(assignableSalespersonCount),
  );
  setText(
    "monthlyWonVehiclesKpi",
    String(summary?.monthlyWonOpportunityCount ?? 0),
  );
  setText(
    "monthlyWonAmountKpi",
    formatCurrency(summary?.monthlyWonOpportunityAmount ?? 0),
  );
}

function renderTableMessage(message) {
  const tableBody = document.getElementById("salespersonTableBody");
  if (!tableBody) return;

  tableBody.replaceChildren();

  const row = document.createElement("tr");
  const cell = document.createElement("td");

  cell.colSpan = 6;
  cell.className =
    "py-10 px-6 text-center font-body-sm text-body-sm text-on-surface-variant";
  cell.textContent = message;

  row.appendChild(cell);
  tableBody.appendChild(row);
}

function createActionButton({
  text,
  action,
  salespersonId,
  className,
  acceptingAssignments,
}) {
  const button = document.createElement("button");

  button.type = "button";
  button.className = className;
  button.dataset.action = action;
  button.dataset.salespersonId = salespersonId;
  button.textContent = text;

  if (typeof acceptingAssignments === "boolean") {
    button.dataset.acceptingAssignments = String(acceptingAssignments);
  }

  return button;
}

function renderSalespersonRows() {
  const tableBody = document.getElementById("salespersonTableBody");
  if (!tableBody) return;

  tableBody.replaceChildren();

  if (state.rowViewModels.length === 0) {
    renderTableMessage("目前尚無業務人員資料");
    return;
  }

  for (const row of state.rowViewModels) {
    const tr = document.createElement("tr");
    tr.className = "hover:bg-surface-container-low/50 transition-colors";

    const idCell = document.createElement("td");
    idCell.className =
      "font-body-md text-body-md py-4 px-6 text-primary font-medium";
    idCell.textContent = row.salespersonId;

    const nameCell = document.createElement("td");
    nameCell.className = "py-4 px-6";

    const nameSpan = document.createElement("span");
    nameSpan.className =
      "font-label-md text-label-md text-sidebar-bg";
    nameSpan.textContent = row.name;
    nameCell.appendChild(nameSpan);

    const customerCountCell = document.createElement("td");
    customerCountCell.className =
      "py-4 px-6 font-body-sm text-body-sm text-on-surface";
    customerCountCell.textContent = `${row.currentCustomerCount} 人`;

    const wonCountCell = document.createElement("td");
    wonCountCell.className =
      "py-4 px-6 font-body-sm text-body-sm text-on-surface";
    wonCountCell.textContent = `${row.monthlyWonOpportunityCount} 筆`;

    const amountCell = document.createElement("td");
    amountCell.className =
      "py-4 px-6 font-body-sm text-body-sm text-on-surface";
    amountCell.textContent = formatCurrency(row.monthlyWonOpportunityAmount);

    const actionCell = document.createElement("td");
    actionCell.className = "py-4 px-6 text-right";

    const actionWrapper = document.createElement("div");
    actionWrapper.className = "erp-table-actions";

    const viewButton = createActionButton({
      text: "查看客戶",
      action: "view-customers",
      salespersonId: row.salespersonId,
      className: "erp-btn-sm is-secondary",
    });

    const assignmentButton = createActionButton({
      text: row.acceptingAssignments ? "停用分配" : "啟用分配",
      action: "toggle-assignment-status",
      salespersonId: row.salespersonId,
      acceptingAssignments: row.acceptingAssignments,
      className: row.acceptingAssignments
        ? "erp-btn-sm is-primary"
        : "erp-btn-sm is-secondary",
    });

    assignmentButton.title = row.acceptingAssignments
      ? "停止將新客戶分配給此業務"
      : "允許將新客戶分配給此業務";

    actionWrapper.appendChild(viewButton);
    actionWrapper.appendChild(assignmentButton);
    actionCell.appendChild(actionWrapper);

    tr.appendChild(idCell);
    tr.appendChild(nameCell);
    tr.appendChild(customerCountCell);
    tr.appendChild(wonCountCell);
    tr.appendChild(amountCell);
    tr.appendChild(actionCell);

    tableBody.appendChild(tr);
  }
}

function rememberInputState(input) {
  if (!input) return;

  if (input.dataset.originalRequired === undefined) {
    input.dataset.originalRequired = String(input.required);
  }

  if (input.dataset.originalPlaceholder === undefined) {
    input.dataset.originalPlaceholder = input.placeholder || "";
  }
}

function restoreInputState(input) {
  if (!input) return;

  input.required = input.dataset.originalRequired === "true";
  input.placeholder = input.dataset.originalPlaceholder || "";
}

function setCreateModeDefaults() {
  const form = document.getElementById("salespersonForm");
  const modalTitle = document.getElementById("salespersonModalTitle");
  const submitButton = document.getElementById(
    "salespersonSubmitButton",
  );
  const businessIdInput = document.getElementById("businessId");
  const idNumberInput = document.getElementById("idNumber");

  if (!form || !modalTitle || !submitButton || !businessIdInput) {
    return;
  }

  rememberInputState(idNumberInput);

  state.salespersonFormMode = "create";
  state.editingSalespersonId = null;

  form.reset();
  modalTitle.textContent = "新增業務人員";
  submitButton.textContent = "新增";
  submitButton.disabled = false;

  businessIdInput.value = "系統自動產生";
  businessIdInput.readOnly = true;

  restoreInputState(idNumberInput);
}

function showSalespersonModal() {
  const modal = document.getElementById("salespersonModal");
  const businessNameInput = document.getElementById("businessName");

  if (!modal) return;

  modal.classList.remove("hidden");
  modal.classList.add("flex");
  modal.setAttribute("aria-hidden", "false");
  document.body.style.overflow = "hidden";

  requestAnimationFrame(() => {
    businessNameInput?.focus();
  });
}

function closeSalespersonModal() {
  const modal = document.getElementById("salespersonModal");
  if (!modal) return;

  modal.classList.add("hidden");
  modal.classList.remove("flex");
  modal.setAttribute("aria-hidden", "true");
  document.body.style.overflow = "";

  setCreateModeDefaults();

  if (state.lastTriggerButton?.isConnected) {
    state.lastTriggerButton.focus();
  }
}

function openCreateSalespersonModal(triggerButton = null) {
  state.lastTriggerButton =
    triggerButton ||
    document.getElementById("openCreateSalespersonButton");

  setCreateModeDefaults();
  showSalespersonModal();
}

async function openEditSalespersonModal(
  salespersonId,
  triggerButton = null,
) {
  let salesperson = state.salespersonMap.get(salespersonId);

  try {
    salesperson = await getSalespersonDetailFromApi(salespersonId);
  } catch (error) {
    console.error("找不到業務資料：", salespersonId, error);

    if (!salesperson) {
      window.alert(`目前無法取得業務人員明細：${error.message}`);
      return;
    }
  }

  state.lastTriggerButton = triggerButton;
  state.salespersonFormMode = "edit";
  state.editingSalespersonId = salespersonId;

  const modalTitle = document.getElementById(
    "salespersonModalTitle",
  );
  const submitButton = document.getElementById(
    "salespersonSubmitButton",
  );
  const businessIdInput = document.getElementById("businessId");
  const businessNameInput =
    document.getElementById("businessName");
  const birthdayInput = document.getElementById("birthday");
  const idNumberInput = document.getElementById("idNumber");
  const mobilePhoneInput =
    document.getElementById("mobilePhone");
  const emailInput = document.getElementById("email");
  const remarksInput = document.getElementById("remarks");

  if (
    !modalTitle ||
    !submitButton ||
    !businessIdInput ||
    !businessNameInput ||
    !birthdayInput ||
    !idNumberInput ||
    !mobilePhoneInput ||
    !emailInput ||
    !remarksInput
  ) {
    return;
  }

  rememberInputState(idNumberInput);

  modalTitle.textContent = "編輯業務人員";
  submitButton.textContent = "儲存修改";
  submitButton.disabled = false;

  businessIdInput.value = salesperson.salespersonId;
  businessIdInput.readOnly = true;
  businessNameInput.value = salesperson.name || "";
  birthdayInput.value = "";

  /*
   * 目前明細 API 未回傳 nationalId。
   * 編輯時留空並從 PUT payload 省略，後端會保留原值。
   */
  idNumberInput.value = "";
  idNumberInput.required = false;
  idNumberInput.placeholder = "留空代表不修改";

  mobilePhoneInput.value = salesperson.phone || "";
  emailInput.value = salesperson.email || "";
  remarksInput.value = salesperson.note || "";

  showSalespersonModal();
}

function buildCreateRequest(formData) {
  return {
    employeeName: normalizeString(formData.businessName),
    nationalId: normalizeString(formData.idNumber) || null,
    employeePhone: normalizeString(formData.mobilePhone) || null,
    employeeEmail: normalizeString(formData.email) || null,
    note: normalizeString(formData.remarks) || null,
    maxActiveOpportunities: 20,
    acceptingAssignments: true,
  };
}

function readSalespersonFormValues() {
  const getValue = (id) => {
    const element = document.getElementById(id);
    if (!element) return "";
    return typeof element.value === "string" ? element.value : "";
  };

  return {
    businessName: getValue("businessName"),
    idNumber: getValue("idNumber"),
    mobilePhone: getValue("mobilePhone"),
    email: getValue("email"),
    birthday: getValue("birthday"),
    remarks: getValue("remarks"),
  };
}

function buildUpdateRequest(formData) {
  const payload = {
    employeeName: normalizeString(formData.businessName),
    employeePhone: normalizeString(formData.mobilePhone),
    employeeEmail: normalizeString(formData.email),
    note: normalizeString(formData.remarks),
  };

  const nationalId = normalizeString(formData.idNumber);

  if (nationalId) {
    payload.nationalId = nationalId;
  }

  return payload;
}

function setSubmitButtonState(button, isSubmitting, mode) {
  if (!button) return;

  button.disabled = isSubmitting;

  if (isSubmitting) {
    button.textContent = mode === "create" ? "新增中……" : "儲存中……";
    return;
  }

  button.textContent = mode === "create" ? "新增" : "儲存修改";
}

async function handleSalespersonFormSubmit(event) {
  event.preventDefault();
  if (blockDemoWriteAction()) return;

  const form = event.currentTarget;
  const submitButton = document.getElementById(
    "salespersonSubmitButton",
  );
  const mode = state.salespersonFormMode;

  if (!form.reportValidity()) {
    return;
  }

  const formData = readSalespersonFormValues();

  setSubmitButtonState(submitButton, true, mode);

  try {
    if (mode === "create") {
      const payload = buildCreateRequest(formData);
      console.log("POST salesperson payload:", payload);
      const created = await createSalesperson(payload);

      await initializeSalesCenterPage();
      setSubmitButtonState(submitButton, false, mode);
      closeSalespersonModal();

      window.alert(
        `業務人員已新增，系統編號：${created.salespersonId}`,
      );
      return;
    }

    if (!state.editingSalespersonId) {
      throw new Error("缺少要編輯的業務編號");
    }

    const payload = buildUpdateRequest(formData);
    const updated = await updateSalesperson(
      state.editingSalespersonId,
      payload,
    );

    await initializeSalesCenterPage();
    setSubmitButtonState(submitButton, false, mode);
    closeSalespersonModal();

    window.alert(`業務人員 ${updated.salespersonId} 已更新`);
  } catch (error) {
    console.error("業務人員儲存失敗：", error);
    window.alert(`儲存失敗：${error.message}`);
    setSubmitButtonState(submitButton, false, mode);
  }
}

function bindModalEvents() {
  const openCreateSalespersonButton = document.getElementById(
    "openCreateSalespersonButton",
  );
  const modal = document.getElementById("salespersonModal");
  const form = document.getElementById("salespersonForm");

  if (openCreateSalespersonButton) {
    openCreateSalespersonButton.addEventListener("click", () => {
      openCreateSalespersonModal(openCreateSalespersonButton);
    });
  }

  if (!modal) return;

  const closeButtons = modal.querySelectorAll(
    "[data-close-salesperson-modal]",
  );

  closeButtons.forEach((button) => {
    button.addEventListener("click", closeSalespersonModal);
  });

  modal.addEventListener("click", (event) => {
    if (event.target === modal) {
      closeSalespersonModal();
    }
  });

  document.addEventListener("keydown", (event) => {
    if (
      event.key === "Escape" &&
      !modal.classList.contains("hidden")
    ) {
      closeSalespersonModal();
    }
  });

  form?.addEventListener("submit", handleSalespersonFormSubmit);
}

async function handleAssignmentStatusToggle(button, salespersonId) {
  if (blockDemoWriteAction()) return;
  const currentStatus =
    button.dataset.acceptingAssignments === "true";
  const nextStatus = !currentStatus;

  const actionText = nextStatus ? "啟用分配" : "停用分配";

  const confirmed = window.confirm(
    `確定要${actionText}業務 ${salespersonId} 嗎？`,
  );

  if (!confirmed) {
    return;
  }

  button.disabled = true;
  const originalText = button.textContent;
  button.textContent = "處理中……";

  try {
    await updateAssignmentStatus(salespersonId, nextStatus);
    await initializeSalesCenterPage();
  } catch (error) {
    console.error("業務分配狀態更新失敗：", error);
    window.alert(`狀態更新失敗：${error.message}`);

    if (button.isConnected) {
      button.disabled = false;
      button.textContent = originalText;
    }
  }
}

function bindTableEvents() {
  const tableBody = document.getElementById(
    "salespersonTableBody",
  );

  if (!tableBody) return;

  tableBody.addEventListener("click", async (event) => {
    const button = event.target.closest("button[data-action]");
    if (!button) return;

    const salespersonId = button.dataset.salespersonId || "";
    if (!salespersonId) return;

    if (button.dataset.action === "view-customers") {
      window.location.href = buildCustomersPageUrl(salespersonId);
      return;
    }

    if (button.dataset.action === "toggle-assignment-status") {
      await handleAssignmentStatusToggle(button, salespersonId);
    }
  });
}

function bindEvents() {
  bindTableEvents();
  document.getElementById("applySalesRangeButton")?.addEventListener("click", async () => {
    try {
      const from = document.getElementById("salesRangeFromInput")?.value;
      const inclusiveTo = document.getElementById("salesRangeToInput")?.value;
      const range = buildSalesDateRangeFromInclusiveDates(from, inclusiveTo);
      state.range = setSalesRangeInUrl(range, { replace: false });
      updatePeriodPresentation();
      await refreshPerformanceSummary();
    } catch (error) {
      setText("salesPeriodStatus", error.message || "日期區間無效");
    }
  });
  window.addEventListener("popstate", async () => {
    const range = getSalesRangeFromUrl();
    if (range.from === state.range.from && range.to === state.range.to) return;
    state.range = range;
    updatePeriodPresentation();
    await refreshPerformanceSummary();
  });
}

async function initializeSalesCenterPage() {
  renderTableMessage("正在載入業務人員資料……");
  state.range = setSalesRangeInUrl(state.range);
  updatePeriodPresentation();

  const [salespersons, performanceSummary] = await Promise.all([
    getSalespersonsForCurrentMode(),
    getSalesCenterSummarySafely(state.range),
  ]);

  const rowViewModels = buildSalespersonRowViewModels(
    salespersons,
    performanceSummary,
  );

  state.salespersons = salespersons;
  state.salespersonMap = new Map(
    salespersons.map((item) => [
      item.salespersonId,
      item,
    ]),
  );
  state.rowViewModels = rowViewModels;

  updateSalesCenterKpis(performanceSummary.summary, salespersons);
  renderSalespersonRows();
  setText(
    "salesPeriodStatus",
    performanceSummary.loadError
      ? `載入失敗：${performanceSummary.loadError.message || "請稍後再試"}`
      : `${state.range.label} 統計已更新`,
  );
}

document.addEventListener("DOMContentLoaded", async () => {
  try {
    if (await redirectSalesUserToOwnWorkspace()) return;
    bindEvents();
    await initializeSalesCenterPage();
  } catch (error) {
    console.error("業務中心資料載入失敗：", error);

    updateSalesCenterKpis(
      {
        totalSalespersonCount: 0,
        monthlyWonOpportunityCount: 0,
        monthlyWonOpportunityAmount: 0,
        monthlyTotalCommission: null,
      },
      [],
    );

    renderTableMessage(
      "目前無法取得業務人員資料，請確認 Spring Boot 是否已啟動。",
    );
  }
});
