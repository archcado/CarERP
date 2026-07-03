import {
  assignCustomerToEmployee,
  getCustomerAssignments,
  getCustomers,
  getEmployees,
  getSalesDictionaries,
  getSalesOpportunities,
  reassignCustomerToEmployee,
  resetCustomerAssignmentDemoData,
  selectPrimaryOpportunity,
  validateSalesDataIntegrity,
} from "../../assets/js/services/sales-data-service.js";

const queryParams = new URLSearchParams(window.location.search);
const isDemoMode = queryParams.get("demo") === "1";

const state = {
  employees: [],
  customers: [],
  assignments: [],
  opportunities: [],
  dictionaries: null,

  customerRows: [],
  filteredRows: [],

  statusFilter: "unassigned",
  searchKeyword: "",

  currentPage: 1,
  pageSize: 10,

  activeCustomerId: null,
  assignmentDraft: null,
  isSaving: false,
  isResetConfirmOpen: false,
  isResetting: false,
  isDemoMode,

  employeeMap: new Map(),
  employeeLoadMap: new Map(),
  activeEmployees: [],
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

function buildEmployeeLoadMap(assignments) {
  const map = new Map();
  for (const assignment of assignments) {
    if (!assignment.isCurrent) continue;
    map.set(assignment.employeeId, (map.get(assignment.employeeId) || 0) + 1);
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
      const currentEmployee =
        currentAssignment && state.employeeMap.get(currentAssignment.employeeId)
          ? state.employeeMap.get(currentAssignment.employeeId)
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
        customerSourceLabel:
          state.sourceLabelMap.get(customer.customerSource) || customer.customerSource,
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
        currentEmployeeId: currentAssignment?.employeeId || null,
        currentEmployeeName: currentEmployee?.name || "尚未分配",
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
  state.employeeMap = new Map(state.employees.map((item) => [item.employeeId, item]));
  state.employeeLoadMap = buildEmployeeLoadMap(state.assignments);
  state.activeEmployees = [...state.employees]
    .filter((employee) => employee.employmentStatus === "active")
    .sort((a, b) => {
      const loadA = state.employeeLoadMap.get(a.employeeId) || 0;
      const loadB = state.employeeLoadMap.get(b.employeeId) || 0;
      if (loadA !== loadB) return loadA - loadB;
      return a.employeeId.localeCompare(b.employeeId, "en");
    });
  state.customerRows = deriveCustomerRows();
}

function renderKpis() {
  const activeRows = state.customerRows;
  const assignedCount = activeRows.filter((row) => row.isAssigned).length;
  const unassignedCount = activeRows.filter((row) => !row.isAssigned).length;
  const activeEmployeeCount = state.activeEmployees.length;
  const averageLoad =
    activeEmployeeCount > 0
      ? Number((assignedCount / activeEmployeeCount).toFixed(1))
      : 0;

  setText("totalCustomersKpi", String(state.customers.length));
  setText("unassignedCustomersKpi", String(unassignedCount));
  setText("assignedCustomersKpi", String(assignedCount));
  setText("activeEmployeesKpi", String(activeEmployeeCount));
  setText("averageLoadKpi", String(averageLoad));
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
      row.currentEmployeeName,
      row.currentEmployeeId,
    ]
      .map((value) => toSafeLowerCase(value))
      .join(" ");
    return searchable.includes(keyword);
  });

  const totalPages = getTotalPages();
  if (state.currentPage > totalPages) {
    state.currentPage = totalPages;
  }
  if (state.currentPage < 1) {
    state.currentPage = 1;
  }

  renderKpis();
  renderStatusFilterButtons();
  renderRows();
  renderResultCount();
  renderPagination();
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

  const employee = row.currentEmployeeId
    ? state.employeeMap.get(row.currentEmployeeId) || null
    : null;

  if (!employee) {
    span.className = "erp-badge is-danger";
    span.textContent = "資料異常";
    return span;
  }

  if (employee.employmentStatus === "inactive") {
    span.className = "erp-badge is-warning";
    span.textContent = "待重新分配";
    return span;
  }

  if (employee.employmentStatus === "resigned") {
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
  button.disabled = state.isSaving || state.isResetting;
  button.textContent =
    state.isSaving || state.isResetting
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
      ? `${getDisplayValue(row.currentEmployeeName)}（${getDisplayValue(row.currentEmployeeId)}）`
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

function closeAssignmentModal({ clearDraft = true } = {}) {
  const modal = document.getElementById("assignmentModal");
  if (!modal) return;
  if (state.isSaving) return;

  modal.classList.add("hidden");
  modal.classList.remove("flex");
  document.body.style.overflow = "";
  if (clearDraft) {
    clearAssignmentDraft();
  }

  setText("modalValidationMessage", "");
  setHidden("modalValidationMessage", true);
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
  if (state.isSaving) {
    updateAssignmentStatusMessage("目前正在儲存客戶分配，請稍後再試。", true);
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

function getEmployeeLoad(employeeId) {
  return state.employeeLoadMap.get(employeeId) || 0;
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
  if (!draft.selectedEmployeeId) {
    return { isValid: false, message: "請先選擇新負責業務。" };
  }

  const targetEmployee = state.employeeMap.get(draft.selectedEmployeeId);
  if (!targetEmployee) {
    return { isValid: false, message: "新負責業務不存在。" };
  }
  if (targetEmployee.employmentStatus !== "active") {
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
    if (!row.currentAssignmentId || !row.currentEmployeeId) {
      return { isValid: false, message: "此客戶目前沒有可重新分配的分配資料。" };
    }
    if (draft.selectedEmployeeId === row.currentEmployeeId) {
      return { isValid: false, message: "新負責業務與目前負責業務相同" };
    }
  }
  if (!draft.isDirty) {
    return { isValid: false, message: "目前尚無待儲存變更。" };
  }

  return { isValid: true, message: "", row, targetEmployee };
}

function updateModalSaveButtonState() {
  const saveButton = document.getElementById("modalSaveButton");
  const validationMessageElement = document.getElementById("modalValidationMessage");
  if (!saveButton || !validationMessageElement) return;

  const validation = validateAssignmentDraft();
  saveButton.disabled = !validation.isValid;
  validationMessageElement.textContent = validation.message;
  setHidden("modalValidationMessage", validation.isValid);
}

function renderModalPreview() {
  const draft = state.assignmentDraft;
  if (!draft) return;

  const row = state.customerRows.find((item) => item.customerId === draft.customerId);
  if (!row) return;

  const selectedEmployee =
    draft.selectedEmployeeId && state.employeeMap.get(draft.selectedEmployeeId)
      ? state.employeeMap.get(draft.selectedEmployeeId)
      : null;
  const currentEmployee =
    row.currentEmployeeId && state.employeeMap.get(row.currentEmployeeId)
      ? state.employeeMap.get(row.currentEmployeeId)
      : null;

  setText("modalPreviewText", "");
  setText("modalLoadPreviewText", "");

  if (!selectedEmployee) {
    return;
  }

  const beforeText = row.isAssigned
    ? `${getDisplayValue(currentEmployee?.name)}（${getDisplayValue(row.currentEmployeeId)}）`
    : "尚未分配";
  const afterText = `${selectedEmployee.name}（${selectedEmployee.employeeId}）`;
  setText("modalPreviewText", `分配前：${beforeText} → 分配後：${afterText}`);

  if (draft.mode === "reassign" && currentEmployee) {
    const currentBefore = getEmployeeLoad(currentEmployee.employeeId);
    const currentAfter =
      draft.selectedEmployeeId === currentEmployee.employeeId
        ? currentBefore
        : currentBefore - 1;
    const targetBefore = getEmployeeLoad(selectedEmployee.employeeId);
    const targetAfter =
      draft.selectedEmployeeId === currentEmployee.employeeId
        ? targetBefore
        : targetBefore + 1;
    setText(
      "modalLoadPreviewText",
      `${currentEmployee.name}：${currentBefore} 位 → ${currentAfter} 位；${selectedEmployee.name}：${targetBefore} 位 → ${targetAfter} 位`,
    );
  } else {
    const targetBefore = getEmployeeLoad(selectedEmployee.employeeId);
    setText(
      "modalLoadPreviewText",
      `${selectedEmployee.name}：${targetBefore} 位 → ${targetBefore + 1} 位`,
    );
  }
}

function handleModalAssigneeChange(employeeId) {
  if (!state.assignmentDraft) return;
  state.assignmentDraft.selectedEmployeeId = employeeId;
  state.assignmentDraft.isDirty = Boolean(employeeId);
  if (
    state.assignmentDraft.mode === "reassign" &&
    employeeId &&
    employeeId === state.assignmentDraft.currentEmployeeId
  ) {
    state.assignmentDraft.isDirty = true;
  }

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

  for (const employee of state.activeEmployees) {
    const option = document.createElement("option");
    option.value = employee.employeeId;
    const load = getEmployeeLoad(employee.employeeId);
    option.textContent = `${employee.name}（目前 ${load} 位）`;
    select.appendChild(option);
  }

  if (row.isAssigned && row.currentEmployeeId) {
    select.value = row.currentEmployeeId;
    handleModalAssigneeChange(row.currentEmployeeId);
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
    currentEmployeeId: row.currentEmployeeId,
    selectedEmployeeId: "",
    createdAt: new Date().toISOString(),
    isDirty: false,
  };

  setText("modalCustomerId", row.customerId);
  setText("modalCustomerName", row.name);
  setText("modalCustomerPhone", getDisplayValue(row.phone));
  setText("modalCustomerVehicle", getDisplayValue(row.preferredVehicleLabel, "尚未設定"));
  if (row.isAssigned) {
    setText(
      "modalCurrentAssignment",
      `目前負責業務：${row.currentEmployeeName}（${row.currentEmployeeId}）`,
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
  const cancelButton = document.getElementById("modalCancelButton");
  const assigneeSelect = document.getElementById("modalAssigneeSelect");
  if (!saveButton || !cancelButton || !assigneeSelect) return;

  saveButton.disabled = isSaving || saveButton.disabled;
  cancelButton.disabled = isSaving;
  assigneeSelect.disabled = isSaving;
  saveButton.textContent = isSaving ? "儲存中…" : "儲存變更";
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

  try {
    const draft = state.assignmentDraft;
    if (draft.mode === "assign") {
      await assignCustomerToEmployee({
        customerId: draft.customerId,
        employeeId: draft.selectedEmployeeId,
        assignmentSource: "manager",
      });
      updateAssignmentStatusMessage(
        `已將「${validation.row.name}」指派給「${validation.targetEmployee.name}」。`,
      );
    } else {
      await reassignCustomerToEmployee({
        customerId: draft.customerId,
        newEmployeeId: draft.selectedEmployeeId,
        assignmentSource: "manager",
      });
      updateAssignmentStatusMessage(
        `已將「${validation.row.name}」由「${validation.row.currentEmployeeName}」重新分配給「${validation.targetEmployee.name}」。`,
      );
    }

    await refreshPageData();
    closeAssignmentModal({ clearDraft: true });
  } catch (error) {
    console.error("儲存客戶分配失敗：", error);
    setText("modalValidationMessage", "儲存失敗，請確認資料後再試。");
    setHidden("modalValidationMessage", false);
    updateAssignmentStatusMessage("儲存失敗，請確認資料後再試。", true);
  } finally {
    state.isSaving = false;
    setModalSavingState(false);
    updateModalSaveButtonState();
  }
}

async function initializePageData() {
  await validateSalesDataIntegrity();

  const [employees, customers, assignments, opportunities, dictionaries] =
    await Promise.all([
      getEmployees(),
      getCustomers(),
      getCustomerAssignments(),
      getSalesOpportunities(),
      getSalesDictionaries(),
    ]);

  state.employees = employees;
  state.customers = customers;
  state.assignments = assignments;
  state.opportunities = opportunities;
  state.dictionaries = dictionaries;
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

    await resetCustomerAssignmentDemoData();

    closeAssignmentModal({ clearDraft: true });
    closeResetConfirmationModal({ force: true });
    clearAssignmentDraft();

    state.currentPage = 1;
    await refreshPageData();

    updateAssignmentStatusMessage("展示資料已重置，客戶分配狀態已恢復。");
  } catch (error) {
    console.error("展示資料重置失敗：", error);
    setResetConfirmError("展示資料重置失敗，請重新整理頁面後再試。");
    updateAssignmentStatusMessage("展示資料重置失敗，請重新整理頁面後再試。", true);
  } finally {
    state.isResetting = false;
    setResetControlsLoading(false);
  }
}

function bindEvents() {
  const tableBody = document.getElementById("customerTableBody");
  const searchInput = document.getElementById("customerSearchInput");
  const modal = document.getElementById("assignmentModal");
  const modalAssigneeSelect = document.getElementById("modalAssigneeSelect");
  const modalCancelButton = document.getElementById("modalCancelButton");
  const modalSaveButton = document.getElementById("modalSaveButton");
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

  if (searchInput) {
    searchInput.addEventListener("input", (event) => {
      state.searchKeyword = event.target.value || "";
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

  if (modalCancelButton) {
    modalCancelButton.addEventListener("click", () => {
      closeAssignmentModal({ clearDraft: true });
    });
  }

  if (modalSaveButton) {
    modalSaveButton.addEventListener("click", async () => {
      await handleSaveAssignment();
    });
  }

  if (modal) {
    modal.addEventListener("click", (event) => {
      if (event.target === modal) {
        closeAssignmentModal({ clearDraft: true });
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
    if (state.isResetConfirmOpen && state.isResetting) {
      return;
    }
    if (state.isResetConfirmOpen && event.key === "Escape") {
      closeResetConfirmationModal();
      return;
    }
    if (event.key === "Escape") {
      closeAssignmentModal({ clearDraft: true });
    }
  });
}

document.addEventListener("DOMContentLoaded", async () => {
  state.isLoading = true;
  state.loadError = null;
  renderRows();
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
    renderRows();
    renderResultCount();
    renderPagination();
    updatePageStateMessage("");
  }
});
