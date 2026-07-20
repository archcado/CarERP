const PERIOD_PATTERN = /^\d{4}-(0[1-9]|1[0-2])$/;
const DATE_PATTERN = /^\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$/;
const CALENDAR_VIEW_SET = new Set(["month", "week", "list"]);

function pad(value) {
  return String(value).padStart(2, "0");
}
export function getCurrentPeriod(referenceDate = new Date()) {
  return `${referenceDate.getFullYear()}-${pad(referenceDate.getMonth() + 1)}`;
}

export function normalizeSalesPeriod(value, fallback = getCurrentPeriod()) {
  const normalized = typeof value === "string" ? value.trim() : "";
  return PERIOD_PATTERN.test(normalized) ? normalized : fallback;
}

function parseDateKey(value) {
  if (typeof value !== "string" || !DATE_PATTERN.test(value)) return null;
  const date = new Date(`${value}T00:00:00Z`);
  return Number.isNaN(date.getTime()) || date.toISOString().slice(0, 10) !== value
    ? null
    : date;
}

function toDateKey(date) {
  return date.toISOString().slice(0, 10);
}

export function getCalendarAnchorForRange(range, referenceDate = new Date()) {
  const referenceKey = `${referenceDate.getFullYear()}-${pad(referenceDate.getMonth() + 1)}-${pad(referenceDate.getDate())}`;
  return referenceKey >= range.from && referenceKey < range.to
    ? referenceKey
    : range.inclusiveTo;
}

export function getCalendarStateFromUrl(
  range,
  search = window.location.search,
  referenceDate = new Date(),
) {
  const params = new URLSearchParams(search);
  const requestedDate = params.get("calendarDate");
  const requestedView = params.get("calendarView");
  const parsedDate = parseDateKey(requestedDate);

  return Object.freeze({
    date: parsedDate
      ? requestedDate
      : getCalendarAnchorForRange(range, referenceDate),
    view: CALENDAR_VIEW_SET.has(requestedView) ? requestedView : "month",
    hasExplicitDate: Boolean(parsedDate),
  });
}

export function setCalendarStateInUrl(
  { date, view },
  { replace = true } = {},
) {
  if (!parseDateKey(date)) throw new Error("行事曆日期格式無效");
  if (!CALENDAR_VIEW_SET.has(view)) throw new Error("行事曆檢視模式無效");

  const url = new URL(window.location.href);
  url.searchParams.set("calendarDate", date);
  url.searchParams.set("calendarView", view);
  window.history[replace ? "replaceState" : "pushState"](
    { ...window.history.state, calendarDate: date, calendarView: view },
    "",
    url,
  );

  return Object.freeze({ date, view });
}

export function buildSalesDateRange(from, to) {
  const fromDate = parseDateKey(from);
  const toDate = parseDateKey(to);
  if (!fromDate || !toDate || fromDate >= toDate) {
    throw new Error("銷售分析日期區間無效");
  }

  const inclusiveEndDate = new Date(toDate);
  inclusiveEndDate.setUTCDate(inclusiveEndDate.getUTCDate() - 1);
  const startLabel = from.replaceAll("-", "/");
  const endLabel = toDateKey(inclusiveEndDate).replaceAll("-", "/");

  return Object.freeze({
    period: null,
    startDate: `${from}T00:00:00+08:00`,
    endDate: `${toDateKey(inclusiveEndDate)}T23:59:59.999+08:00`,
    from,
    to,
    inclusiveTo: toDateKey(inclusiveEndDate),
    label: `${startLabel}–${endLabel}`,
  });
}

export function buildSalesDateRangeFromInclusiveDates(from, inclusiveTo) {
  const inclusiveEndDate = parseDateKey(inclusiveTo);
  if (!inclusiveEndDate) throw new Error("結束日期格式無效");
  const toExclusive = new Date(inclusiveEndDate);
  toExclusive.setUTCDate(toExclusive.getUTCDate() + 1);
  return buildSalesDateRange(from, toDateKey(toExclusive));
}

export function getSalesRangeFromUrl(search = window.location.search) {
  const params = new URLSearchParams(search);
  const from = params.get("from");
  const to = params.get("to");
  try {
    if (from || to) return buildSalesDateRange(from, to);
  } catch {
    // Invalid ranges fall back to the compatible month query below.
  }
  return buildSalesAnalysisPeriod(normalizeSalesPeriod(params.get("period")));
}

export function setSalesRangeInUrl(range, { replace = true } = {}) {
  const normalized = buildSalesDateRange(range.from, range.to);
  const url = new URL(window.location.href);
  url.searchParams.delete("period");
  url.searchParams.set("from", normalized.from);
  url.searchParams.set("to", normalized.to);
  window.history[replace ? "replaceState" : "pushState"](
    { ...window.history.state, from: normalized.from, to: normalized.to },
    "",
    url,
  );
  window.dispatchEvent(
    new CustomEvent("sales-range-change", { detail: normalized }),
  );
  return normalized;
}

export function appendSalesRangeToParams(params, range) {
  params.delete("period");
  params.set("from", range.from);
  params.set("to", range.to);
  return params;
}

export function getSalesPeriodFromUrl(search = window.location.search) {
  const params = new URLSearchParams(search);
  return normalizeSalesPeriod(params.get("period"));
}

export function setSalesPeriodInUrl(period, { replace = true } = {}) {
  const normalized = normalizeSalesPeriod(period);
  const url = new URL(window.location.href);
  url.searchParams.set("period", normalized);
  window.history[replace ? "replaceState" : "pushState"](
    { ...window.history.state, period: normalized },
    "",
    url,
  );
  return normalized;
}

export function appendSalesPeriodToUrl(href, period) {
  const url = new URL(href, window.location.href);
  url.searchParams.set("period", normalizeSalesPeriod(period));
  return `${url.pathname.split("/").pop()}${url.search}${url.hash}`;
}

export function buildSalesAnalysisPeriod(period) {
  const normalized = normalizeSalesPeriod(period);
  const [year, month] = normalized.split("-").map(Number);
  const nextMonth = new Date(year, month, 1);
  const endDate = new Date(nextMonth.getTime() - 1);
  const nextPeriod = `${nextMonth.getFullYear()}-${pad(nextMonth.getMonth() + 1)}`;

  return Object.freeze({
    period: normalized,
    startDate: `${normalized}-01T00:00:00+08:00`,
    endDate: `${endDate.getFullYear()}-${pad(endDate.getMonth() + 1)}-${pad(endDate.getDate())}T23:59:59.999+08:00`,
    from: `${normalized}-01`,
    to: `${nextPeriod}-01`,
    label: `${year}/${pad(month)}`,
  });
}
