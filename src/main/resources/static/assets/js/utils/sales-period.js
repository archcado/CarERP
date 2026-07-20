const PERIOD_PATTERN = /^\d{4}-(0[1-9]|1[0-2])$/;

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

