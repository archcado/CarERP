const DATA_BASE_URL = new URL("../../data/sales/", import.meta.url);
const CUSTOMER_ASSIGNMENT_API_URL = "/api/sales/customer-assignments";
const SALESPERSON_API_URL = "/api/sales/salespersons";
const SALES_PERFORMANCE_API_URL = "/api/sales/performance-summary";
const SALES_ACTIVITY_API_URL = "/api/sales/activities";
const SALES_OPPORTUNITY_API_URL = "/api/sales/opportunities";

const DATASET_CONFIG = Object.freeze({
  employees: { file: "employees.json", rootKey: "employees" },
  customers: { file: "customers.json", rootKey: "customers" },
  salesOpportunities: {
    file: "sales-opportunities.json",
    rootKey: "salesOpportunities",
  },
  customerAssignments: {
    file: "customer-assignments.json",
    rootKey: "customerAssignments",
  },
  salesActivities: {
    file: "sales-activities.json",
    rootKey: "salesActivities",
  },
  customerFollowUps: {
    file: "customer-follow-ups.json",
    rootKey: "customerFollowUps",
  },
  salesDictionaries: {
    file: "sales-dictionaries.json",
    rootKey: null,
  },
});

const datasetCache = new Map();
const loadingPromiseCache = new Map();
const performanceSummaryPromiseCache = new Map();
let integrityValidationPromise = null;
const CUSTOMER_ASSIGNMENTS_WORKING_KEY =
  "zhifu-erp.sales.customer-assignments.v2";
const REQUIRED_SALES_STAGES = Object.freeze([
  { code: "assignedCustomer", label: "已分配客戶", order: 1 },
  { code: "requirementConfirmed", label: "需求已確認", order: 2 },
  { code: "storeExperienceCompleted", label: "已到店體驗", order: 3 },
  { code: "quotationSent", label: "報價已送出", order: 4 },
  { code: "contractSigned", label: "合約已簽署", order: 5 },
  { code: "dealCompleted", label: "交易已完成", order: 6 },
]);
const SALES_STAGE_ALIAS_MAP = Object.freeze({
  assignedCustomer: "assignedCustomer",
  requirementConfirmed: "requirementConfirmed",
  storeExperienceCompleted: "storeExperienceCompleted",
  quotationSent: "quotationSent",
  contractSigned: "contractSigned",
  dealCompleted: "dealCompleted",

  newCustomer: "assignedCustomer",
  vehicleViewing: "storeExperienceCompleted",
  testDrive: "storeExperienceCompleted",
  quotation: "quotationSent",
  contract: "contractSigned",
  dealClosed: "dealCompleted",
});

function deepClone(value) {
  if (typeof structuredClone === "function") {
    return structuredClone(value);
  }
  return JSON.parse(JSON.stringify(value));
}

function assertArray(value, datasetName) {
  if (!Array.isArray(value)) {
    throw new Error(`Invalid dataset shape: ${datasetName} must be an array.`);
  }
}

function parseDate(value, fieldName) {
  if (value === null || value === undefined || value === "") {
    return null;
  }
  const dateValue = new Date(value);
  if (Number.isNaN(dateValue.getTime())) {
    throw new Error(`Invalid date format at field "${fieldName}": ${value}`);
  }
  return dateValue;
}

function toMonthKey(dateValue) {
  const year = dateValue.getFullYear();
  const month = `${dateValue.getMonth() + 1}`.padStart(2, "0");
  return `${year}-${month}`;
}

function isCurrentMonth(dateValue, referenceDate = new Date()) {
  return toMonthKey(dateValue) === toMonthKey(referenceDate);
}

function dedupeById(items, idField, datasetName) {
  const idSet = new Set();
  for (const item of items) {
    const id = item[idField];
    if (!id || typeof id !== "string") {
      throw new Error(
        `Invalid ID in ${datasetName}: field "${idField}" is required.`,
      );
    }
    if (idSet.has(id)) {
      throw new Error(`Duplicate ID in ${datasetName}: ${id}`);
    }
    idSet.add(id);
  }
}

function requireNumberOrNull(value, fieldName) {
  if (value === null) return;
  if (typeof value !== "number" || Number.isNaN(value)) {
    throw new Error(`Field "${fieldName}" must be a number or null.`);
  }
}

function getOpportunityDealAmount(opportunity) {
  return opportunity.quotedAmount ?? opportunity.expectedAmount ?? 0;
}

export function normalizeSalesStageCode(stageCode) {
  if (typeof stageCode !== "string" || stageCode.trim() === "") {
    return null;
  }
  const normalized = SALES_STAGE_ALIAS_MAP[stageCode];
  return normalized || null;
}

export function selectPrimaryOpportunity(opportunities) {
  if (!Array.isArray(opportunities) || opportunities.length === 0) {
    return null;
  }

  const toTimestamp = (value) => parseDate(value, "opportunity.date").getTime();

  const openOpportunities = opportunities
    .filter((item) => item.status === "open")
    .sort((a, b) => toTimestamp(b.createdAt) - toTimestamp(a.createdAt));

  if (openOpportunities.length > 0) {
    return openOpportunities[0];
  }

  return [...opportunities].sort((a, b) => {
    const timeA = a.closedAt ? toTimestamp(a.closedAt) : toTimestamp(a.createdAt);
    const timeB = b.closedAt ? toTimestamp(b.closedAt) : toTimestamp(b.createdAt);
    return timeB - timeA;
  })[0];
}

async function fetchJson(path) {
  const response = await fetch(path);

  if (!response.ok) {
    throw new Error(
      `Data load failed: ${response.status} ${response.statusText} (${path.toString()})`,
    );
  }

  return response.json();
}

async function fetchApiJson(path, options = {}) {
  const response = await fetch(path, {
    ...options,
    headers: {
      Accept: "application/json",
      ...(options.body ? { "Content-Type": "application/json" } : {}),
      ...(options.headers || {}),
    },
  });
  const text = await response.text();
  let payload = null;
  if (text) {
    try {
      payload = JSON.parse(text);
    } catch (_error) {
      payload = text;
    }
  }
  if (!response.ok) {
    const message =
      payload && typeof payload === "object" && payload.message
        ? payload.message
        : `API request failed: ${response.status} ${response.statusText}`;
    throw new Error(message);
  }
  return payload;
}

function normalizeAssignmentApiResponse(assignment) {
  return {
    assignmentId: assignment.assignmentId,
    customerId: assignment.customerId,
    customerName: assignment.customerName ?? "",
    salespersonId: assignment.salespersonId,
    assignedAt: assignment.assignedAt,
    unassignedAt: assignment.endedAt ?? null,
    isCurrent: assignment.current === true,
    assignmentSource: assignment.assignmentSource,
    note: assignment.note ?? "",
  };
}

function isDemoModeEnabled() {
  if (typeof window === "undefined" || !window.location) {
    return false;
  }
  const searchParams = new URLSearchParams(window.location.search || "");
  return searchParams.get("demo") === "1";
}

function normalizeEmploymentStatus(status) {
  const normalized = String(status ?? "").trim().toLowerCase();
  if (normalized === "active" || normalized === "inactive" || normalized === "resigned") {
    return normalized;
  }
  return normalized || "inactive";
}

function normalizeSalespersonApiResponse(item) {
  const salespersonId = String(item?.salespersonId ?? "");
  const employeeId = String(item?.employeeId ?? "");
  return {
    salespersonId,
    salespersonCode: salespersonId,
    employeeId,
    employeeCode: employeeId,
    name: item?.employeeName ?? "",
    phone: item?.employeePhone ?? "",
    email: item?.employeeEmail ?? "",
    employmentStatus: normalizeEmploymentStatus(item?.employmentStatus),
    maxActiveOpportunities: item?.maxActiveOpportunities ?? 0,
    acceptingAssignments: Boolean(item?.acceptingAssignments),
    note: item?.note ?? "",
    positionName: item?.positionName ?? "",
    createdAt: item?.createdAt ?? null,
    updatedAt: item?.updatedAt ?? null,
  };
}

function normalizeSalespersonCustomerApiResponse(item) {
  return {
    customerId: item?.customerId ?? "",
    name: item?.name ?? "",
    phone: item?.phone ?? "",
    email: item?.email ?? "",
    customerSource: item?.customerSource ?? "",
    budgetMin: item?.budgetMin ?? null,
    budgetMax: item?.budgetMax ?? null,
    preferredBrand: item?.preferredBrand ?? null,
    preferredModel: item?.preferredModel ?? null,
    customerStatus: item?.customerStatus ?? "",
    createdAt: item?.createdAt ?? null,
    updatedAt: item?.updatedAt ?? null,
    note: item?.note ?? "",
    opportunityId: item?.opportunityId ?? null,
    stage: item?.stage ?? null,
    opportunityStatus: item?.opportunityStatus ?? null,
    expectedAmount: item?.expectedAmount ?? null,
    quotedAmount: item?.quotedAmount ?? null,
    lastContactAt: item?.lastContactAt ?? null,
    latestActivityType: item?.latestActivityType ?? null,
    latestActivitySummary: item?.latestActivitySummary ?? null,
    latestActivityResult: item?.latestActivityResult ?? null,
    followUpId: item?.followUpId ?? null,
    nextFollowUpAt: item?.nextFollowUpAt ?? null,
    followUpType: item?.followUpType ?? null,
    followUpPurpose: item?.followUpPurpose ?? null,
    followUpPriority: item?.followUpPriority ?? null,
    followUpStatus: item?.followUpStatus ?? null,
  };
}

function normalizeSalesActivityApiResponse(item) {
  return {
    activityId: item?.activityId ?? "",
    salespersonId: item?.salespersonId ?? "",
    employeeId: item?.employeeId ?? "",
    salespersonName: item?.salespersonName ?? "",
    customerId: item?.customerId ?? "",
    customerName: item?.customerName ?? "",
    opportunityId: item?.opportunityId ?? null,
    activityTypeCode: item?.activityTypeCode ?? null,
    activityTypeName: item?.activityTypeName ?? null,
    activityType: item?.activityTypeCode ?? null,
    activityAt: item?.activityAt ?? null,
    activityDate: item?.activityAt ?? null,
    summary: item?.summary ?? "",
    description: item?.summary ?? "",
    result: item?.result ?? null,
    note: item?.note ?? null,
    nextFollowUpAt: null,
  };
}

function normalizeSalesOpportunityApiResponse(item) {
  return {
    opportunityId: item?.opportunityId ?? "",
    customerId: item?.customerId ?? "",
    ownerSalespersonId: item?.ownerSalespersonId ?? "",
    stage:
      normalizeSalesStageCode(item?.stage) ||
      (typeof item?.stage === "string" ? item.stage : ""),
    status: item?.status ?? "",
    expectedAmount: item?.expectedAmount ?? null,
    quotedAmount: item?.quotedAmount ?? null,
    probability: item?.probability ?? 0,
    expectedCloseDate: item?.expectedCloseDate ?? null,
    completedAt: item?.completedAt ?? null,
    lostAt: item?.lostAt ?? null,
    lostStage: item?.lostStage ?? null,
    closedAt: item?.closedAt ?? null,
    lostReasonCode: item?.lostReasonCode ?? null,
    note: item?.note ?? "",
    createdAt: item?.createdAt ?? null,
  };
}

function appendSalesOpportunityQueryParams(searchParams, filters = {}) {
  const appendIfPresent = (key, value) => {
    if (value === undefined || value === null) return;
    const normalized = String(value).trim();
    if (!normalized) return;
    searchParams.set(key, normalized);
  };

  appendIfPresent("salespersonId", filters.salespersonId);
  appendIfPresent("stage", filters.stage);
  appendIfPresent("status", filters.status);
  appendIfPresent("from", filters.from);
  appendIfPresent("to", filters.to);
}

function appendSalesActivityQueryParams(searchParams, filters = {}) {
  const appendIfPresent = (key, value) => {
    if (value === undefined || value === null) return;
    const normalized = String(value).trim();
    if (!normalized) return;
    searchParams.set(key, normalized);
  };

  appendIfPresent("salespersonId", filters.salespersonId);
  appendIfPresent("customerId", filters.customerId);
  appendIfPresent("activityType", filters.activityType);
  appendIfPresent("from", filters.from);
  appendIfPresent("to", filters.to);

  if (filters.page !== undefined && filters.page !== null && `${filters.page}` !== "") {
    searchParams.set("page", String(filters.page));
  }
  if (filters.size !== undefined && filters.size !== null && `${filters.size}` !== "") {
    searchParams.set("size", String(filters.size));
  }
}

function extractArrayPayload(payload, datasetName) {
  if (Array.isArray(payload)) {
    return payload;
  }
  if (payload && typeof payload === "object" && Array.isArray(payload.value)) {
    return payload.value;
  }
  throw new Error(`Invalid dataset shape: ${datasetName} must be an array.`);
}

export function clearSalesDataCache() {
  datasetCache.clear();
  loadingPromiseCache.clear();
  performanceSummaryPromiseCache.clear();
  integrityValidationPromise = null;
}

function getLocalStorage() {
  try {
    if (typeof window !== "undefined" && window.localStorage) {
      return window.localStorage;
    }
    if (typeof localStorage !== "undefined") {
      return localStorage;
    }
  } catch (_error) {
    return null;
  }
  return null;
}

function normalizeWorkingAssignmentsPayload(payload) {
  if (Array.isArray(payload)) {
    return payload;
  }
  if (
    payload &&
    typeof payload === "object" &&
    Array.isArray(payload.customerAssignments)
  ) {
    return payload.customerAssignments;
  }
  throw new Error("Working assignment payload must be an array.");
}

function validateWorkingAssignments(
  assignments,
  salespersonIdSet,
  customerIdSet,
  assignmentSourceCodeSet,
) {
  assertArray(assignments, "customerAssignments(working)");
  dedupeById(assignments, "assignmentId", "customerAssignments(working)");

  const currentAssignmentCounter = new Map();
  for (const assignment of assignments) {
    if (!customerIdSet.has(assignment.customerId)) {
      throw new Error(
        `customerAssignments(working) invalid customerId: ${assignment.assignmentId}`,
      );
    }
    if (!salespersonIdSet.has(assignment.salespersonId)) {
      throw new Error(
        `customerAssignments(working) invalid salespersonId: ${assignment.assignmentId}`,
      );
    }
    if (!assignmentSourceCodeSet.has(assignment.assignmentSource)) {
      throw new Error(
        `customerAssignments(working) invalid assignmentSource: ${assignment.assignmentId}`,
      );
    }

    parseDate(
      assignment.assignedAt,
      `customerAssignments(working).assignedAt(${assignment.assignmentId})`,
    );
    parseDate(
      assignment.unassignedAt,
      `customerAssignments(working).unassignedAt(${assignment.assignmentId})`,
    );

    if (assignment.isCurrent) {
      if (assignment.unassignedAt !== null) {
        throw new Error(
          `customerAssignments(working) current assignment cannot have unassignedAt: ${assignment.assignmentId}`,
        );
      }
      const count = (currentAssignmentCounter.get(assignment.customerId) || 0) + 1;
      currentAssignmentCounter.set(assignment.customerId, count);
      if (count > 1) {
        throw new Error(
          `customerAssignments(working) duplicate current assignment for customerId: ${assignment.customerId}`,
        );
      }
    }
  }
}

async function loadCustomerAssignmentsWithWorkingCopy() {
  const payload = await fetchApiJson(CUSTOMER_ASSIGNMENT_API_URL);
  const assignments = extractArrayPayload(payload, "customerAssignments(API)");
  return assignments.map(normalizeAssignmentApiResponse);
}

function createAssignmentId(existingAssignments) {
  const existingIdSet = new Set(existingAssignments.map((item) => item.assignmentId));

  for (let index = 0; index < 20; index += 1) {
    const candidate =
      typeof crypto !== "undefined" && typeof crypto.randomUUID === "function"
        ? crypto.randomUUID()
        : `ASN-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
    if (!existingIdSet.has(candidate)) {
      return candidate;
    }
  }

  throw new Error("Unable to generate unique assignmentId.");
}

function saveCustomerAssignmentWorkingCopy(assignments) {
  const storage = getLocalStorage();
  if (!storage) {
    throw new Error("localStorage is not available for assignment persistence.");
  }

  storage.setItem(
    CUSTOMER_ASSIGNMENTS_WORKING_KEY,
    JSON.stringify({
      version: 1,
      customerAssignments: assignments,
    }),
  );
}

async function loadDataset(datasetName) {
  if (datasetCache.has(datasetName)) {
    return datasetCache.get(datasetName);
  }

  if (loadingPromiseCache.has(datasetName)) {
    return loadingPromiseCache.get(datasetName);
  }

  const config = DATASET_CONFIG[datasetName];
  if (!config) {
    throw new Error(`Unknown dataset: ${datasetName}`);
  }

  const loadingPromise = (async () => {
    const fileUrl = new URL(config.file, DATA_BASE_URL);
    const payload = await fetchJson(fileUrl);
    const parsed = config.rootKey ? payload[config.rootKey] : payload;

    if (config.rootKey) {
      assertArray(parsed, datasetName);
    } else if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
      throw new Error(
        `Invalid dataset shape: ${datasetName} must be an object.`,
      );
    }

    datasetCache.set(datasetName, parsed);
    return parsed;
  })();

  loadingPromiseCache.set(datasetName, loadingPromise);

  try {
    return await loadingPromise;
  } finally {
    loadingPromiseCache.delete(datasetName);
  }
}

async function loadAllDatasets() {
  const [
    employees,
    customers,
    salesOpportunities,
    customerAssignments,
    salesActivities,
    customerFollowUps,
    salesDictionaries,
  ] = await Promise.all([
    loadDataset("employees"),
    loadDataset("customers"),
    loadDataset("salesOpportunities"),
    loadCustomerAssignmentsWithWorkingCopy(),
    loadDataset("salesActivities"),
    loadDataset("customerFollowUps"),
    loadDataset("salesDictionaries"),
  ]);

  return {
    employees,
    customers,
    salesOpportunities,
    customerAssignments,
    salesActivities,
    customerFollowUps,
    salesDictionaries,
  };
}

export async function validateSalesDataIntegrity() {
  const {
    employees,
    customers,
    salesOpportunities,
    customerAssignments,
    salesActivities,
    customerFollowUps,
    salesDictionaries,
  } = await loadAllDatasets();

  dedupeById(employees, "employeeId", "employees");
  dedupeById(employees, "employeeCode", "employees");
  dedupeById(employees, "salespersonId", "employees");
  dedupeById(customers, "customerId", "customers");
  dedupeById(salesOpportunities, "opportunityId", "salesOpportunities");
  dedupeById(customerAssignments, "assignmentId", "customerAssignments");
  dedupeById(salesActivities, "activityId", "salesActivities");
  dedupeById(customerFollowUps, "followUpId", "customerFollowUps");

  const salespersonIdSet = new Set(
    employees.map((item) => item.salespersonId),
  );
  const customerIdSet = new Set(customers.map((item) => item.customerId));
  const opportunityIdSet = new Set(
    salesOpportunities.map((item) => item.opportunityId),
  );

  const stageCodeSet = new Set(
    (salesDictionaries.salesStages || [])
      .map((item) => normalizeSalesStageCode(item.code))
      .filter((item) => Boolean(item)),
  );
  const statusCodeSet = new Set(
    (salesDictionaries.opportunityStatuses || []).map((item) => item.code),
  );
  const activityTypeCodeSet = new Set(
    (salesDictionaries.activityTypes || []).map((item) => item.code),
  );
  const customerSourceCodeSet = new Set(
    (salesDictionaries.customerSources || []).map((item) => item.code),
  );
  const employmentStatusCodeSet = new Set(
    (salesDictionaries.employmentStatuses || []).map((item) => item.code),
  );
  const assignmentSourceCodeSet = new Set(
    (salesDictionaries.assignmentSources || []).map((item) => item.code),
  );
  const customerStatusCodeSet = new Set(
    (salesDictionaries.customerStatuses || []).map((item) => item.code),
  );
  const stageOrderSet = new Set();

  if ((salesDictionaries.salesStages || []).length !== REQUIRED_SALES_STAGES.length) {
    throw new Error("salesStages must contain exactly 6 active stages.");
  }

  for (const requiredStage of REQUIRED_SALES_STAGES) {
    if (!stageCodeSet.has(requiredStage.code)) {
      throw new Error(`salesStages missing required stage: ${requiredStage.code}`);
    }
  }

  for (const stage of salesDictionaries.salesStages || []) {
    const normalizedCode = normalizeSalesStageCode(stage.code);
    if (normalizedCode !== stage.code) {
      throw new Error(`salesStages contains deprecated stage code: ${stage.code}`);
    }
    const requiredStage = REQUIRED_SALES_STAGES.find(
      (item) => item.code === stage.code,
    );
    if (!requiredStage) {
      throw new Error(`salesStages contains unsupported stage code: ${stage.code}`);
    }
    if (stage.label !== requiredStage.label) {
      throw new Error(`salesStages label mismatch: ${stage.code} -> ${stage.label}`);
    }
    if (stage.order !== requiredStage.order) {
      throw new Error(`salesStages order mismatch: ${stage.code} -> ${stage.order}`);
    }
    if (stage.isActive === false) {
      throw new Error(`salesStages must be active: ${stage.code}`);
    }
    if (stageOrderSet.has(stage.order)) {
      throw new Error(`salesStages duplicate order: ${stage.order}`);
    }
    stageOrderSet.add(stage.order);
  }

  for (const requiredStage of REQUIRED_SALES_STAGES) {
    if (!stageOrderSet.has(requiredStage.order)) {
      throw new Error(`salesStages missing order: ${requiredStage.order}`);
    }
  }

  for (const employee of employees) {
    if (!employee.salespersonId || typeof employee.salespersonId !== "string") {
      throw new Error(
        `employees missing salespersonId: ${employee.employeeId}`,
      );
    }
    if (!employmentStatusCodeSet.has(employee.employmentStatus)) {
      throw new Error(
        `employees invalid employmentStatus: ${employee.employeeId} -> ${employee.employmentStatus}`,
      );
    }
    parseDate(employee.hireDate, `employees.hireDate(${employee.employeeId})`);
    parseDate(
      employee.birthDate,
      `employees.birthDate(${employee.employeeId})`,
    );
    parseDate(
      employee.terminatedAt,
      `employees.terminatedAt(${employee.employeeId})`,
    );
  }

  for (const customer of customers) {
    if (!customerSourceCodeSet.has(customer.customerSource)) {
      throw new Error(
        `customers invalid customerSource: ${customer.customerId} -> ${customer.customerSource}`,
      );
    }
    if (!customerStatusCodeSet.has(customer.customerStatus)) {
      throw new Error(
        `customers invalid customerStatus: ${customer.customerId} -> ${customer.customerStatus}`,
      );
    }
    requireNumberOrNull(
      customer.budgetMin,
      `customers.budgetMin(${customer.customerId})`,
    );
    requireNumberOrNull(
      customer.budgetMax,
      `customers.budgetMax(${customer.customerId})`,
    );
    parseDate(
      customer.createdAt,
      `customers.createdAt(${customer.customerId})`,
    );
  }

  for (const opportunity of salesOpportunities) {
    if (!customerIdSet.has(opportunity.customerId)) {
      throw new Error(
        `salesOpportunities invalid customerId: ${opportunity.opportunityId} -> ${opportunity.customerId}`,
      );
    }
    if (!salespersonIdSet.has(opportunity.ownerSalespersonId)) {
      throw new Error(
        `salesOpportunities invalid ownerSalespersonId: ${opportunity.opportunityId} -> ${opportunity.ownerSalespersonId}`,
      );
    }
    const normalizedStage = normalizeSalesStageCode(opportunity.stage);
    if (!normalizedStage || !stageCodeSet.has(normalizedStage)) {
      throw new Error(
        `salesOpportunities invalid stage: ${opportunity.opportunityId} -> ${opportunity.stage}`,
      );
    }
    if (!statusCodeSet.has(opportunity.status)) {
      throw new Error(
        `salesOpportunities invalid status: ${opportunity.opportunityId} -> ${opportunity.status}`,
      );
    }
    requireNumberOrNull(
      opportunity.expectedAmount,
      `salesOpportunities.expectedAmount(${opportunity.opportunityId})`,
    );
    requireNumberOrNull(
      opportunity.quotedAmount,
      `salesOpportunities.quotedAmount(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.createdAt,
      `salesOpportunities.createdAt(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.expectedCloseDate,
      `salesOpportunities.expectedCloseDate(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.closedAt,
      `salesOpportunities.closedAt(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.completedAt,
      `salesOpportunities.completedAt(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.lostAt,
      `salesOpportunities.lostAt(${opportunity.opportunityId})`,
    );

    // 驗證 won 狀態
    if (opportunity.status === "won") {
      if (normalizedStage !== "dealCompleted") {
        throw new Error(
          `salesOpportunities won status must have stage=dealCompleted: ${opportunity.opportunityId}`,
        );
      }
      if (!opportunity.completedAt) {
        throw new Error(
          `salesOpportunities won status must have completedAt: ${opportunity.opportunityId}`,
        );
      }
      if (opportunity.lostAt || opportunity.lostStage) {
        throw new Error(
          `salesOpportunities won status must not have lostAt/lostStage: ${opportunity.opportunityId}`,
        );
      }
      // 驗證 completedAt >= createdAt
      const createdAt = new Date(opportunity.createdAt);
      const completedAt = new Date(opportunity.completedAt);
      if (completedAt < createdAt) {
        throw new Error(
          `salesOpportunities completedAt must be >= createdAt: ${opportunity.opportunityId}`,
        );
      }
      // closedAt 應等於 completedAt
      if (opportunity.closedAt && opportunity.closedAt !== opportunity.completedAt) {
        console.warn(
          `salesOpportunities closedAt differs from completedAt: ${opportunity.opportunityId}`,
        );
      }
    }

    // 驗證 lost 狀態
    if (opportunity.status === "lost") {
      if (!opportunity.lostAt) {
        throw new Error(
          `salesOpportunities lost status must have lostAt: ${opportunity.opportunityId}`,
        );
      }
      if (!opportunity.lostStage) {
        throw new Error(
          `salesOpportunities lost status must have lostStage: ${opportunity.opportunityId}`,
        );
      }
      if (opportunity.completedAt) {
        throw new Error(
          `salesOpportunities lost status must not have completedAt: ${opportunity.opportunityId}`,
        );
      }
      // 驗證 lostStage 是有效階段
      if (!stageCodeSet.has(opportunity.lostStage)) {
        throw new Error(
          `salesOpportunities invalid lostStage: ${opportunity.opportunityId} -> ${opportunity.lostStage}`,
        );
      }
      // 驗證 lostAt >= createdAt
      const createdAt = new Date(opportunity.createdAt);
      const lostAt = new Date(opportunity.lostAt);
      if (lostAt < createdAt) {
        throw new Error(
          `salesOpportunities lostAt must be >= createdAt: ${opportunity.opportunityId}`,
        );
      }
    }

    // 驗證 open 狀態
    if (opportunity.status === "open") {
      if (opportunity.completedAt || opportunity.lostAt || opportunity.lostStage) {
        throw new Error(
          `salesOpportunities open status must not have completedAt/lostAt/lostStage: ${opportunity.opportunityId}`,
        );
      }
    }

    if (opportunity.status === "won" && opportunity.closedAt === null) {
      throw new Error(
        `salesOpportunities won status must have closedAt: ${opportunity.opportunityId}`,
      );
    }
    if (opportunity.status === "lost" && opportunity.closedAt === null) {
      throw new Error(
        `salesOpportunities lost status must have closedAt: ${opportunity.opportunityId}`,
      );
    }
    if (normalizedStage === "dealCompleted" && opportunity.status !== "won") {
      throw new Error(
        `salesOpportunities dealCompleted stage must be won: ${opportunity.opportunityId}`,
      );
    }
  }

  const currentAssignmentCounter = new Map();
  for (const assignment of customerAssignments) {
    if (!customerIdSet.has(assignment.customerId)) {
      throw new Error(
        `customerAssignments invalid customerId: ${assignment.assignmentId} -> ${assignment.customerId}`,
      );
    }
    if (!salespersonIdSet.has(assignment.salespersonId)) {
      throw new Error(
        `customerAssignments invalid salespersonId: ${assignment.assignmentId} -> ${assignment.salespersonId}`,
      );
    }
    // 分配來源由後端字典與 FK 驗證；前端 JSON 字典可能尚未同步 runtime schema。
    parseDate(
      assignment.assignedAt,
      `customerAssignments.assignedAt(${assignment.assignmentId})`,
    );
    parseDate(
      assignment.unassignedAt,
      `customerAssignments.unassignedAt(${assignment.assignmentId})`,
    );

    if (assignment.isCurrent) {
      const count =
        (currentAssignmentCounter.get(assignment.customerId) || 0) + 1;
      currentAssignmentCounter.set(assignment.customerId, count);
      if (count > 1) {
        throw new Error(
          `customerAssignments duplicate current assignment for customerId: ${assignment.customerId}`,
        );
      }
      if (assignment.unassignedAt !== null) {
        throw new Error(
          `customerAssignments current assignment cannot have unassignedAt: ${assignment.assignmentId}`,
        );
      }
    }
  }

  for (const activity of salesActivities) {
    if (!customerIdSet.has(activity.customerId)) {
      throw new Error(
        `salesActivities invalid customerId: ${activity.activityId} -> ${activity.customerId}`,
      );
    }
    if (!salespersonIdSet.has(activity.salespersonId)) {
      throw new Error(
        `salesActivities invalid salespersonId: ${activity.activityId} -> ${activity.salespersonId}`,
      );
    }
    if (
      activity.opportunityId !== null &&
      !opportunityIdSet.has(activity.opportunityId)
    ) {
      throw new Error(
        `salesActivities invalid opportunityId: ${activity.activityId} -> ${activity.opportunityId}`,
      );
    }
    if (!activityTypeCodeSet.has(activity.activityType)) {
      throw new Error(
        `salesActivities invalid activityType: ${activity.activityId} -> ${activity.activityType}`,
      );
    }
    parseDate(
      activity.activityAt,
      `salesActivities.activityAt(${activity.activityId})`,
    );
    parseDate(
      activity.nextFollowUpAt,
      `salesActivities.nextFollowUpAt(${activity.activityId})`,
    );
  }

  for (const followUp of customerFollowUps) {
    if (!customerIdSet.has(followUp.customerId)) {
      throw new Error(
        `customerFollowUps invalid customerId: ${followUp.followUpId} -> ${followUp.customerId}`,
      );
    }
    if (!salespersonIdSet.has(followUp.salespersonId)) {
      throw new Error(
        `customerFollowUps invalid salespersonId: ${followUp.followUpId} -> ${followUp.salespersonId}`,
      );
    }
    if (
      followUp.opportunityId !== null &&
      !opportunityIdSet.has(followUp.opportunityId)
    ) {
      throw new Error(
        `customerFollowUps invalid opportunityId: ${followUp.followUpId} -> ${followUp.opportunityId}`,
      );
    }
    if (!activityTypeCodeSet.has(followUp.followUpType)) {
      throw new Error(
        `customerFollowUps invalid followUpType: ${followUp.followUpId} -> ${followUp.followUpType}`,
      );
    }
    parseDate(
      followUp.scheduledAt,
      `customerFollowUps.scheduledAt(${followUp.followUpId})`,
    );
    parseDate(
      followUp.completedAt,
      `customerFollowUps.completedAt(${followUp.followUpId})`,
    );
    parseDate(
      followUp.cancelledAt,
      `customerFollowUps.cancelledAt(${followUp.followUpId})`,
    );
  }

  return {
    isValid: true,
    checkedAt: new Date().toISOString(),
  };
}

async function ensureIntegrity() {
  if (!isDemoModeEnabled()) {
    return {
      isValid: true,
      checkedAt: new Date().toISOString(),
      mode: "api",
    };
  }

  if (!integrityValidationPromise) {
    integrityValidationPromise = validateSalesDataIntegrity().catch((error) => {
      integrityValidationPromise = null;
      throw error;
    });
  }
  return integrityValidationPromise;
}

function sortByDateAsc(items, key) {
  return [...items].sort((a, b) => {
    const dateA = parseDate(a[key], `${key}(sortA)`);
    const dateB = parseDate(b[key], `${key}(sortB)`);
    return dateA - dateB;
  });
}

function getLatestActivityByCustomer(activities) {
  const latestMap = new Map();

  for (const activity of activities) {
    const current = latestMap.get(activity.customerId);
    if (!current) {
      latestMap.set(activity.customerId, activity);
      continue;
    }
    const currentDate = parseDate(current.activityAt, "activityAt(current)");
    const nextDate = parseDate(activity.activityAt, "activityAt(next)");
    if (nextDate > currentDate) {
      latestMap.set(activity.customerId, activity);
    }
  }

  return latestMap;
}

export async function getSalespersons() {
  const payload = await fetchApiJson(SALESPERSON_API_URL);
  const salespersons = extractArrayPayload(payload, "salespersons(API)");
  return salespersons.map(normalizeSalespersonApiResponse);
}

export async function getCustomers() {
  const [salespersons, unassignedCustomers] = await Promise.all([
    getSalespersons(),
    getUnassignedCustomers(),
  ]);
  const assignedCustomersBySalesperson = await Promise.all(
    salespersons.map((salesperson) =>
      getCustomersBySalespersonId(salesperson.salespersonId),
    ),
  );
  const customersById = new Map();
  const putCustomer = (item) => {
    if (!item?.customerId) return;
    customersById.set(item.customerId, {
      customerId: item.customerId,
      name: item.name ?? "",
      phone: item.phone ?? "",
      email: item.email ?? "",
      customerSource: item.customerSource ?? "",
      budgetMin: item.budgetMin ?? null,
      budgetMax: item.budgetMax ?? null,
      preferredBrand: item.preferredBrand ?? null,
      preferredModel: item.preferredModel ?? null,
      customerStatus: item.customerStatus ?? "active",
      createdAt: item.createdAt ?? null,
      updatedAt: item.updatedAt ?? null,
      note: item.note ?? "",
    });
  };

  for (const customers of assignedCustomersBySalesperson) {
    for (const customer of customers) {
      putCustomer(customer);
    }
  }

  for (const customer of unassignedCustomers) {
    if (customersById.has(customer.customerId)) continue;
    putCustomer(customer);
  }

  return [...customersById.values()];
}

export async function getSalesOpportunities(filters = {}) {
  if (isDemoModeEnabled()) {
    await ensureIntegrity();
    const opportunities = await loadDataset("salesOpportunities");
    return deepClone(
      opportunities.map((item) => ({
        ...item,
        stage: normalizeSalesStageCode(item.stage) || item.stage,
      })),
    );
  }

  const searchParams = new URLSearchParams();
  appendSalesOpportunityQueryParams(searchParams, filters);
  const query = searchParams.toString();
  const apiPath = query
    ? `${SALES_OPPORTUNITY_API_URL}?${query}`
    : SALES_OPPORTUNITY_API_URL;

  const payload = await fetchApiJson(apiPath);
  const opportunities = extractArrayPayload(
    payload,
    "salesOpportunities(API)",
  );

  return opportunities.map(normalizeSalesOpportunityApiResponse);
}

export async function getCustomerAssignments() {
  return deepClone(await loadCustomerAssignmentsWithWorkingCopy());
}

export async function getSalesActivities(filters = {}) {
  if (isDemoModeEnabled()) {
    await ensureIntegrity();
    const allItems = deepClone(await loadDataset("salesActivities"));
    const page = Math.max(0, Number(filters.page) || 0);
    const size = Math.max(1, Number(filters.size) || 20);
    const filteredItems = allItems.filter((item) => {
      if (filters.salespersonId && item.salespersonId !== filters.salespersonId) return false;
      if (filters.customerId && item.customerId !== filters.customerId) return false;
      if (filters.activityType && item.activityType !== filters.activityType) return false;
      const activityDate = item.activityAt ? new Date(item.activityAt) : null;
      if (filters.from && (!activityDate || activityDate < new Date(`${filters.from}T00:00:00+08:00`))) return false;
      if (filters.to && (!activityDate || activityDate >= new Date(`${filters.to}T00:00:00+08:00`))) return false;
      return true;
    });
    const totalElements = filteredItems.length;
    return {
      items: filteredItems.slice(page * size, page * size + size),
      page,
      size,
      totalElements,
      totalPages: totalElements === 0 ? 0 : Math.ceil(totalElements / size),
    };
  }

  const searchParams = new URLSearchParams();
  appendSalesActivityQueryParams(searchParams, filters);
  const query = searchParams.toString();
  const apiPath = query
    ? `${SALES_ACTIVITY_API_URL}?${query}`
    : SALES_ACTIVITY_API_URL;

  const payload = await fetchApiJson(apiPath);
  if (!payload || typeof payload !== "object" || !Array.isArray(payload.items)) {
    throw new Error("Invalid activity list payload from API.");
  }

  return {
    items: payload.items.map(normalizeSalesActivityApiResponse),
    page: Number(payload.page) || 0,
    size: Number(payload.size) || 20,
    totalElements: Number(payload.totalElements) || 0,
    totalPages: Number(payload.totalPages) || 0,
  };
}

export async function getCustomerFollowUps() {
  await ensureIntegrity();
  return deepClone(await loadDataset("customerFollowUps"));
}

export async function getSalesDictionaries() {
  await ensureIntegrity();
  const dictionaries = deepClone(await loadDataset("salesDictionaries"));
  dictionaries.salesStages = (dictionaries.salesStages || [])
    .map((item) => ({
      ...item,
      code: normalizeSalesStageCode(item.code) || item.code,
    }))
    .sort((a, b) => a.order - b.order);
  return dictionaries;
}

export async function getSalesStages() {
  const dictionaries = await getSalesDictionaries();
  return [...(dictionaries.salesStages || [])]
    .filter((item) => item.isActive !== false)
    .sort((a, b) => a.order - b.order);
}

export async function getSalesStageByCode(stageCode) {
  const normalizedStageCode = normalizeSalesStageCode(stageCode);
  if (!normalizedStageCode) return null;
  const stages = await getSalesStages();
  return stages.find((item) => item.code === normalizedStageCode) || null;
}

export async function getSalesStageLabel(stageCode) {
  const stage = await getSalesStageByCode(stageCode);
  return stage ? stage.label : null;
}

export async function getOpportunitiesByStage(stageCode) {
  const normalizedStageCode = normalizeSalesStageCode(stageCode);
  if (!normalizedStageCode) {
    return [];
  }
  const opportunities = await getSalesOpportunities();
  return opportunities.filter((item) => item.stage === normalizedStageCode);
}

export async function getSalespersonById(salespersonId) {
  if (!salespersonId || typeof salespersonId !== "string") {
    return null;
  }
  try {
    const payload = await fetchApiJson(
      `${SALESPERSON_API_URL}/${encodeURIComponent(salespersonId)}`,
    );
    return normalizeSalespersonApiResponse(payload);
  } catch (error) {
    if (error instanceof Error && /404/.test(error.message)) {
      return null;
    }
    throw error;
  }
}

export async function getCustomerById(customerId) {
  const customers = await getCustomers();
  return customers.find((item) => item.customerId === customerId) || null;
}

export async function getOpportunityById(opportunityId) {
  const opportunities = await getSalesOpportunities();
  return (
    opportunities.find((item) => item.opportunityId === opportunityId) || null
  );
}

export async function getCurrentAssignmentByCustomerId(customerId) {
  const assignments = await getCustomerAssignments();
  const currentList = assignments.filter(
    (item) => item.customerId === customerId && item.isCurrent,
  );
  if (currentList.length > 1) {
    throw new Error(
      `Multiple current assignments detected for customerId: ${customerId}`,
    );
  }
  return currentList[0] || null;
}

export async function getCustomersBySalespersonId(salespersonId) {
  if (!salespersonId || typeof salespersonId !== "string") {
    return [];
  }
  const payload = await fetchApiJson(
    `${SALESPERSON_API_URL}/${encodeURIComponent(salespersonId)}/customers`,
  );
  const customers = extractArrayPayload(
    payload,
    "salespersonCustomers(API)",
  );
  return customers.map(normalizeSalespersonCustomerApiResponse);
}

export async function getOpportunitiesBySalespersonId(salespersonId) {
  const opportunities = await getSalesOpportunities();
  return opportunities.filter(
    (item) => item.ownerSalespersonId === salespersonId,
  );
}

export async function getActivitiesByCustomerId(customerId) {
  const result = await getSalesActivities({ customerId, page: 0, size: 100 });
  return sortByDateAsc(
    result.items.filter((item) => item.customerId === customerId),
    "activityAt",
  );
}

export async function getUnassignedCustomers() {
  const payload = await fetchApiJson(
    `${CUSTOMER_ASSIGNMENT_API_URL}/unassigned`,
  );
  const unassignedCustomers = extractArrayPayload(
    payload,
    "unassignedCustomers(API)",
  );
  return unassignedCustomers.map((customer) => ({
    customerId: customer.customerId,
    name: customer.name,
    phone: customer.phone,
    email: customer.email ?? null,
    customerSource: customer.customerSource,
    preferredBrand: customer.preferredBrand,
    preferredModel: customer.preferredModel,
    customerStatus: "active",
    createdAt: customer.createdAt,
  }));
}

export async function assignCustomerToSalesperson({
  customerId,
  salespersonId,
  assignmentSource = "manager",
  note = "",
}) {
  const payload = await fetchApiJson(CUSTOMER_ASSIGNMENT_API_URL, {
    method: "POST",
    body: JSON.stringify({
      customerId,
      salespersonId,
      assignmentSource,
      note,
    }),
  });
  return normalizeAssignmentApiResponse(payload);
}

async function assignCustomerToSalespersonLegacy({
  customerId,
  salespersonId,
  assignmentSource = "manager",
  note = "",
}) {
  await ensureIntegrity();

  if (!customerId || typeof customerId !== "string") {
    throw new Error("assignCustomerToSalesperson requires a valid customerId.");
  }
  if (!salespersonId || typeof salespersonId !== "string") {
    throw new Error(
      "assignCustomerToSalesperson requires a valid salespersonId.",
    );
  }

  const [salespersons, customers, dictionaries] = await Promise.all([
    getSalespersons(),
    getCustomers(),
    getSalesDictionaries(),
  ]);

  const customer = customers.find((item) => item.customerId === customerId);
  if (!customer) {
    throw new Error(`Customer not found: ${customerId}`);
  }
  if (customer.customerStatus !== "active") {
    throw new Error(
      `Customer is not assignable because status is "${customer.customerStatus}": ${customerId}`,
    );
  }

  const salesperson = salespersons.find(
    (item) => item.salespersonId === salespersonId,
  );
  if (!salesperson) {
    throw new Error(`Salesperson not found: ${salespersonId}`);
  }
  if (salesperson.employmentStatus !== "active") {
    throw new Error(
      `Inactive salesperson cannot receive new assignments: ${salespersonId}`,
    );
  }
  if (salesperson.acceptingAssignments === false) {
    throw new Error(`Salesperson is not accepting assignments: ${salespersonId}`);
  }

  const validAssignmentSourceSet = new Set(
    (dictionaries.assignmentSources || []).map((item) => item.code),
  );
  if (!validAssignmentSourceSet.has(assignmentSource)) {
    throw new Error(`Invalid assignmentSource: ${assignmentSource}`);
  }

  const assignments = await loadCustomerAssignmentsWithWorkingCopy();
  const currentAssignment = assignments.find(
    (item) => item.customerId === customerId && item.isCurrent,
  );
  if (currentAssignment) {
    throw new Error(
      `Customer already has a current assignment: ${customerId} -> ${currentAssignment.salespersonId}`,
    );
  }

  const newAssignment = {
    assignmentId: createAssignmentId(assignments),
    customerId,
    salespersonId,
    assignedAt: new Date().toISOString(),
    unassignedAt: null,
    isCurrent: true,
    assignmentSource,
    note: String(note ?? ""),
  };

  assignments.push(newAssignment);
  saveCustomerAssignmentWorkingCopy(assignments);

  datasetCache.delete("customerAssignments");
  loadingPromiseCache.delete("customerAssignments");

  return deepClone(newAssignment);
}

export async function reassignCustomerToSalesperson({
  customerId,
  newSalespersonId,
  note = "",
}) {
  const currentAssignment = await getCurrentAssignmentByCustomerId(customerId);
  if (!currentAssignment) {
    throw new Error(`No current assignment found for customer: ${customerId}`);
  }

  const payload = await fetchApiJson(
    `${CUSTOMER_ASSIGNMENT_API_URL}/${encodeURIComponent(currentAssignment.assignmentId)}/reassign`,
    {
      method: "PUT",
      body: JSON.stringify({
        newSalespersonId,
        reason: note || "管理員重新分配",
      }),
    },
  );

  return {
    previousAssignment: currentAssignment,
    newAssignment: normalizeAssignmentApiResponse(payload),
  };
}

async function reassignCustomerToSalespersonLegacy({
  customerId,
  newSalespersonId,
  assignmentSource = "manager",
  note = "",
}) {
  await ensureIntegrity();

  if (!customerId || typeof customerId !== "string") {
    throw new Error(
      "reassignCustomerToSalesperson requires a valid customerId.",
    );
  }
  if (!newSalespersonId || typeof newSalespersonId !== "string") {
    throw new Error(
      "reassignCustomerToSalesperson requires a valid newSalespersonId.",
    );
  }

  const [salespersons, customers, dictionaries] = await Promise.all([
    getSalespersons(),
    getCustomers(),
    getSalesDictionaries(),
  ]);

  const customer = customers.find((item) => item.customerId === customerId);
  if (!customer) {
    throw new Error(`Customer not found: ${customerId}`);
  }
  if (customer.customerStatus !== "active") {
    throw new Error(
      `Customer is not reassignable because status is "${customer.customerStatus}": ${customerId}`,
    );
  }

  const targetSalesperson = salespersons.find(
    (item) => item.salespersonId === newSalespersonId,
  );
  if (!targetSalesperson) {
    throw new Error(`Salesperson not found: ${newSalespersonId}`);
  }
  if (targetSalesperson.employmentStatus !== "active") {
    throw new Error(
      `Inactive salesperson cannot receive reassignment: ${newSalespersonId}`,
    );
  }
  if (targetSalesperson.acceptingAssignments === false) {
    throw new Error(
      `Salesperson is not accepting assignments: ${newSalespersonId}`,
    );
  }

  const validAssignmentSourceSet = new Set(
    (dictionaries.assignmentSources || []).map((item) => item.code),
  );
  if (!validAssignmentSourceSet.has(assignmentSource)) {
    throw new Error(`Invalid assignmentSource: ${assignmentSource}`);
  }

  const assignments = await loadCustomerAssignmentsWithWorkingCopy();
  const currentAssignment = assignments.find(
    (item) => item.customerId === customerId && item.isCurrent,
  );
  if (!currentAssignment) {
    throw new Error(
      `No current assignment found for customer ${customerId}; use assignCustomerToSalesperson instead.`,
    );
  }
  if (currentAssignment.salespersonId === newSalespersonId) {
    throw new Error(
      `New assignee is the same as current assignee: ${customerId} -> ${newSalespersonId}`,
    );
  }

  const now = new Date().toISOString();
  const closedPreviousAssignment = {
    ...currentAssignment,
    isCurrent: false,
    unassignedAt: now,
  };
  const newAssignment = {
    assignmentId: createAssignmentId(assignments),
    customerId,
    salespersonId: newSalespersonId,
    assignedAt: now,
    unassignedAt: null,
    isCurrent: true,
    assignmentSource,
    note: String(note ?? ""),
  };

  const nextAssignments = assignments.map((item) =>
    item.assignmentId === currentAssignment.assignmentId
      ? closedPreviousAssignment
      : item,
  );
  nextAssignments.push(newAssignment);

  saveCustomerAssignmentWorkingCopy(nextAssignments);
  datasetCache.delete("customerAssignments");
  loadingPromiseCache.delete("customerAssignments");

  return {
    previousAssignment: deepClone(closedPreviousAssignment),
    newAssignment: deepClone(newAssignment),
  };
}

export async function resetCustomerAssignmentDemoData() {
  const storage = getLocalStorage();
  let removedKey = null;
  if (storage) {
    storage.removeItem(CUSTOMER_ASSIGNMENTS_WORKING_KEY);
    removedKey = CUSTOMER_ASSIGNMENTS_WORKING_KEY;
  }

  datasetCache.delete("customerAssignments");
  loadingPromiseCache.delete("customerAssignments");

  return {
    success: true,
    removedKey,
  };
}

function resolveAnalysisPeriod(period) {
  if (typeof period === "string" && /^\d{4}-(0[1-9]|1[0-2])$/.test(period)) {
    return period;
  }
  const now = new Date();
  const month = `${now.getMonth() + 1}`.padStart(2, "0");
  return `${now.getFullYear()}-${month}`;
}

function parseRequiredNumber(value, fieldName) {
  const numericValue = Number(value);
  if (!Number.isFinite(numericValue)) {
    throw new Error(`Invalid numeric field "${fieldName}" in performance summary.`);
  }
  return numericValue;
}

function normalizeSalesPerformanceSummaryPayload(payload, query) {
  if (!payload || typeof payload !== "object") {
    throw new Error("Invalid performance summary payload.");
  }

  const summaryPayload = payload.summary;
  const salespersonsPayload = payload.salespersons;

  if (!summaryPayload || typeof summaryPayload !== "object") {
    throw new Error("Invalid performance summary shape: summary is required.");
  }

  if (!Array.isArray(salespersonsPayload)) {
    throw new Error("Invalid performance summary shape: salespersons must be an array.");
  }

  const summary = {
    totalSalespersonCount: parseRequiredNumber(
      summaryPayload.totalSalespersonCount,
      "summary.totalSalespersonCount",
    ),
    monthlyWonOpportunityCount: parseRequiredNumber(
      summaryPayload.monthlyWonOpportunityCount,
      "summary.monthlyWonOpportunityCount",
    ),
    monthlyWonOpportunityAmount: parseRequiredNumber(
      summaryPayload.monthlyWonOpportunityAmount,
      "summary.monthlyWonOpportunityAmount",
    ),
    monthlyTotalCommission:
      summaryPayload.monthlyTotalCommission === null ||
      summaryPayload.monthlyTotalCommission === undefined
        ? null
        : parseRequiredNumber(
            summaryPayload.monthlyTotalCommission,
            "summary.monthlyTotalCommission",
          ),
  };

  const salespersons = salespersonsPayload.map((item) => ({
    salespersonId: String(item?.salespersonId ?? ""),
    employeeId: String(item?.employeeId ?? ""),
    employeeName: item?.employeeName ?? "",
    acceptingAssignments: Boolean(item?.acceptingAssignments),
    currentCustomerCount: parseRequiredNumber(
      item?.currentCustomerCount,
      "salespersons.currentCustomerCount",
    ),
    periodAssignedCustomerCount: parseRequiredNumber(
      item?.periodAssignedCustomerCount ?? item?.currentCustomerCount,
      "salespersons.periodAssignedCustomerCount",
    ),
    monthlyWonOpportunityCount: parseRequiredNumber(
      item?.monthlyWonOpportunityCount,
      "salespersons.monthlyWonOpportunityCount",
    ),
    monthlyWonOpportunityAmount: parseRequiredNumber(
      item?.monthlyWonOpportunityAmount,
      "salespersons.monthlyWonOpportunityAmount",
    ),
  }));

  return {
    period: typeof payload.period === "string" && payload.period ? payload.period : query.period,
    from: payload.from ?? query.from,
    to: payload.to ?? query.to,
    summary,
    salespersons,
  };
}

function resolvePerformanceQuery(value) {
  if (value && typeof value === "object" && value.from && value.to) {
    return {
      period: null,
      from: String(value.from),
      to: String(value.to),
      cacheKey: `range:${value.from}:${value.to}`,
      query: `from=${encodeURIComponent(value.from)}&to=${encodeURIComponent(value.to)}`,
    };
  }
  const period = resolveAnalysisPeriod(value);
  return {
    period,
    from: null,
    to: null,
    cacheKey: `period:${period}`,
    query: `period=${encodeURIComponent(period)}`,
  };
}

export async function getSalesPerformanceSummary(periodOrRange) {
  const resolvedQuery = resolvePerformanceQuery(periodOrRange);
  if (performanceSummaryPromiseCache.has(resolvedQuery.cacheKey)) {
    return deepClone(await performanceSummaryPromiseCache.get(resolvedQuery.cacheKey));
  }

  const loadingPromise = (async () => {
    const payload = await fetchApiJson(
      `${SALES_PERFORMANCE_API_URL}?${resolvedQuery.query}`,
    );
    return normalizeSalesPerformanceSummaryPayload(payload, resolvedQuery);
  })();

  performanceSummaryPromiseCache.set(resolvedQuery.cacheKey, loadingPromise);
  try {
    return deepClone(await loadingPromise);
  } finally {
    performanceSummaryPromiseCache.delete(resolvedQuery.cacheKey);
  }
}

export async function getSalespersonSalesSummary(salespersonId, period) {
  const performanceSummary = await getSalesPerformanceSummary(period);
  const salesperson = performanceSummary.salespersons.find(
    (item) => item.salespersonId === salespersonId,
  );

  if (!salesperson) {
    throw new Error(`Salesperson not found in performance summary: ${salespersonId}`);
  }

  return {
    employeeId: salesperson.employeeId,
    salespersonId: salesperson.salespersonId,
    currentAssignedCustomerCount: salesperson.currentCustomerCount,
    openOpportunityCount: null,
    monthlyWonOpportunityCount: salesperson.monthlyWonOpportunityCount,
    monthlyWonAmount: salesperson.monthlyWonOpportunityAmount,
    overdueFollowUpCustomerCount: null,
    monthlyCommissionAmount: performanceSummary.summary.monthlyTotalCommission,
    commissionDataAvailable: false,
    period: performanceSummary.period,
  };
}

export async function getSalesCenterSummary(period) {
  const performanceSummary = await getSalesPerformanceSummary(period);
  return {
    totalEmployeeCount: performanceSummary.summary.totalSalespersonCount,
    activeEmployeeCount: performanceSummary.summary.totalSalespersonCount,
    monthlyWonVehicleCount: performanceSummary.summary.monthlyWonOpportunityCount,
    monthlyWonOpportunityCount: performanceSummary.summary.monthlyWonOpportunityCount,
    monthlyWonAmount: performanceSummary.summary.monthlyWonOpportunityAmount,
    monthlyWonOpportunityAmount: performanceSummary.summary.monthlyWonOpportunityAmount,
    monthlyCommissionAmount: performanceSummary.summary.monthlyTotalCommission,
    commissionDataAvailable: false,
    period: performanceSummary.period,
  };
}

export async function getSalesFunnelSummary() {
  const [activeStages, opportunities] = await Promise.all([
    getSalesStages(),
    getSalesOpportunities(),
  ]);

  const includedOpportunities = opportunities.filter(
    (item) => item.status !== "cancelled",
  );

  const stageCountMap = {};
  for (const stage of activeStages) {
    stageCountMap[stage.code] = 0;
  }

  for (const item of includedOpportunities) {
    if (Object.prototype.hasOwnProperty.call(stageCountMap, item.stage)) {
      stageCountMap[item.stage] += 1;
    }
  }

  const stageCounts = activeStages.map((stage) => ({
    stageCode: stage.code,
    stageLabel: stage.label,
    stageOrder: stage.order,
    count: stageCountMap[stage.code] || 0,
  }));

  const adjacentConversionRates = [];
  for (let index = 0; index < stageCounts.length - 1; index += 1) {
    const fromStage = stageCounts[index];
    const toStage = stageCounts[index + 1];
    const conversionRate =
      fromStage.count > 0
        ? Number(((toStage.count / fromStage.count) * 100).toFixed(2))
        : null;

    adjacentConversionRates.push({
      fromStageCode: fromStage.stageCode,
      toStageCode: toStage.stageCode,
      fromCount: fromStage.count,
      toCount: toStage.count,
      conversionRate,
    });
  }

  const denominatorStageCode =
    activeStages.length > 0 ? activeStages[0].code : null;
  const denominatorCount = denominatorStageCode
    ? stageCountMap[denominatorStageCode]
    : 0;
  const wonCount = includedOpportunities.filter(
    (item) => item.status === "won",
  ).length;
  const dealCloseConversionRate =
    denominatorCount > 0
      ? Number(((wonCount / denominatorCount) * 100).toFixed(2))
      : null;

  let maxDropOffStage = null;
  let maxDropOffValue = Number.NEGATIVE_INFINITY;
  for (const conversion of adjacentConversionRates) {
    const dropValue = conversion.fromCount - conversion.toCount;
    if (dropValue > maxDropOffValue) {
      maxDropOffValue = dropValue;
      maxDropOffStage = {
        fromStageCode: conversion.fromStageCode,
        toStageCode: conversion.toStageCode,
        dropCount: dropValue,
      };
    }
  }

  return {
    denominatorStageCode,
    denominatorCount,
    wonCount,
    dealCloseConversionRate,
    stageCounts,
    adjacentConversionRates,
    maxDropOffStage,
  };
}

const SalesDataService = {
  getSalespersons,
  getCustomers,
  getSalesOpportunities,
  getCustomerAssignments,
  getSalesActivities,
  getCustomerFollowUps,
  getSalesDictionaries,
  getSalesStages,
  getSalesStageByCode,
  getSalesStageLabel,
  normalizeSalesStageCode,
  selectPrimaryOpportunity,
  getSalespersonById,
  getCustomerById,
  getOpportunityById,
  getCurrentAssignmentByCustomerId,
  getCustomersBySalespersonId,
  getOpportunitiesBySalespersonId,
  getOpportunitiesByStage,
  getActivitiesByCustomerId,
  getUnassignedCustomers,
  getSalesPerformanceSummary,
  getSalespersonSalesSummary,
  getSalesCenterSummary,
  getSalesFunnelSummary,
  assignCustomerToSalesperson,
  reassignCustomerToSalesperson,
  resetCustomerAssignmentDemoData,
  clearSalesDataCache,
  validateSalesDataIntegrity,
};

export default SalesDataService;
