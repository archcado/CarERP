(function () {
  "use strict";

  const CURRENT_USER_KEY = "carErpCurrentUser";
  const REMEMBERED_USER_KEY = "carErpRememberedUser";
  const LOGIN_PATH = "/pages/login/login.html";
  const DASHBOARD_PATH = "/pages/dashboard/dashboard.html";
  const originalFetch = window.fetch.bind(window);
  const PUBLIC_AUTH_PATHS = new Set([
    "/api/auth/login",
    "/api/auth/quick-login",
    "/api/auth/forgot-password",
    "/api/auth/forgot-password/send-code",
    "/api/auth/forgot-password/verify-code",
  ]);

  const PAGE_ROLES = Object.freeze({
    "/pages/dashboard/": ["ADMIN", "ACCOUNTING", "SALES"],
    "/pages/user-management/": ["ADMIN"],
    "/pages/accounting-management/": ["ADMIN", "ACCOUNTING"],
    "/pages/sales-center/customer-distribute.html": ["ADMIN"],
    "/pages/sales-center/": ["ADMIN", "SALES"],
    "/pages/vehicle-management/": ["ADMIN", "ACCOUNTING", "SALES"],
    "/pages/vehicle-registry/": ["ADMIN", "ACCOUNTING", "SALES"],
    "/pages/customer-management/": ["ADMIN", "SALES"],
    "/pages/order-management/": ["ADMIN", "ACCOUNTING", "SALES"],
    "/pages/document-management/": ["ADMIN", "ACCOUNTING", "SALES"],
  });

  function getStorageValue(key) {
    return sessionStorage.getItem(key) || localStorage.getItem(key);
  }

  function decodeTokenPayload(token) {
    try {
      const payload = token.split(".")[1];
      if (!payload) return null;
      const normalized = payload.replace(/-/g, "+").replace(/_/g, "/");
      const decoded = decodeURIComponent(
        atob(normalized)
          .split("")
          .map((char) => `%${(`00${char.charCodeAt(0).toString(16)}`).slice(-2)}`)
          .join(""),
      );
      return JSON.parse(decoded);
    } catch (error) {
      console.warn("JWT 格式無法解析", error);
      return null;
    }
  }

  function isTokenUsable(token) {
    const payload = decodeTokenPayload(token);
    return Boolean(payload && payload.exp && payload.exp * 1000 > Date.now());
  }

  function normalizeUser(user) {
    if (!user) return null;
    return {
      token: String(user.token || ""),
      account: String(user.loginAccount || user.account || ""),
      id: String(user.employeeId || user.id || ""),
      employeeId: String(user.employeeId || user.id || ""),
      displayName: String(user.employeeName || user.displayName || user.name || ""),
      email: String(user.email || user.employeeEmail || ""),
      role: String(user.roleCode || user.role || "").toUpperCase(),
      roleName: String(user.roleName || user.roleCode || user.role || ""),
      avatarUrl: String(user.avatarUrl || "../../assets/images/avatar-default.jpg"),
      permissions: Array.isArray(user.permissions) ? user.permissions : [],
      loginAt: user.loginAt || new Date().toISOString(),
    };
  }

  function clearCurrentUser() {
    sessionStorage.removeItem(CURRENT_USER_KEY);
    localStorage.removeItem(CURRENT_USER_KEY);
    window.dispatchEvent(new CustomEvent("currentUserChanged", { detail: null }));
  }

  function forgetRememberedUser() {
    localStorage.removeItem(REMEMBERED_USER_KEY);
  }

  function getRememberedUser() {
    const raw = localStorage.getItem(REMEMBERED_USER_KEY);
    if (!raw) return null;
    try {
      const user = normalizeUser(JSON.parse(raw));
      const payload = user ? decodeTokenPayload(user.token) : null;
      if (!user || !isTokenUsable(user.token) || !payload?.credentialVersion) {
        forgetRememberedUser();
        return null;
      }
      return user;
    } catch (error) {
      console.warn("快速登入資料格式錯誤", error);
      forgetRememberedUser();
      return null;
    }
  }

  function getCurrentUser() {
    const raw = getStorageValue(CURRENT_USER_KEY);
    if (!raw) return null;
    try {
      const user = normalizeUser(JSON.parse(raw));
      if (!user || !isTokenUsable(user.token)) {
        clearCurrentUser();
        return null;
      }
      return user;
    } catch (error) {
      console.warn("目前登入者資料格式錯誤", error);
      clearCurrentUser();
      return null;
    }
  }

  function setCurrentUser(user, persistent = false) {
    const normalized = normalizeUser(user);
    if (!normalized || !isTokenUsable(normalized.token)) {
      throw new Error("登入回應未包含有效 token");
    }
    clearCurrentUser();
    const storage = persistent ? localStorage : sessionStorage;
    storage.setItem(CURRENT_USER_KEY, JSON.stringify(normalized));
    if (persistent) {
      localStorage.setItem(REMEMBERED_USER_KEY, JSON.stringify(normalized));
    } else {
      forgetRememberedUser();
    }
    window.dispatchEvent(new CustomEvent("currentUserChanged", { detail: normalized }));
    return normalized;
  }

  function isLoggedIn() {
    return Boolean(getCurrentUser());
  }

  function getAllowedRolesForPage(pathname = window.location.pathname) {
    const entry = Object.entries(PAGE_ROLES).find(([path]) => pathname.includes(path));
    return entry ? entry[1] : ["ADMIN", "ACCOUNTING", "SALES"];
  }

  function enforcePageAccess() {
    if (window.location.pathname.endsWith(LOGIN_PATH)) return true;
    const user = getCurrentUser();
    if (!user) {
      window.location.replace(LOGIN_PATH);
      return false;
    }
    if (!getAllowedRolesForPage().includes(user.role)) {
      window.location.replace(DASHBOARD_PATH);
      return false;
    }
    return true;
  }

  function bindCurrentUser(rootElement = document) {
    const user = getCurrentUser();
    if (!user) return;
    rootElement.querySelectorAll("[data-current-user-name]")
      .forEach((element) => { element.textContent = user.displayName || user.account; });
    rootElement.querySelectorAll("[data-current-user-role]")
      .forEach((element) => { element.textContent = user.roleName; });
    rootElement.querySelectorAll("[data-current-user-avatar]")
      .forEach((element) => {
        element.src = user.avatarUrl;
        element.alt = `使用者頭像：${user.displayName || user.account}`;
      });
  }

  function shouldAuthorize(input) {
    try {
      const rawUrl = typeof input === "string" ? input : input.url;
      const url = new URL(rawUrl, window.location.href);
      return url.pathname.startsWith("/api/")
        && !PUBLIC_AUTH_PATHS.has(url.pathname);
    } catch (_error) {
      return false;
    }
  }

  window.fetch = async function authenticatedFetch(input, init = {}) {
    if (!shouldAuthorize(input)) return originalFetch(input, init);
    const user = getCurrentUser();
    const headers = new Headers(init.headers || (input instanceof Request ? input.headers : undefined));
    if (user && !headers.has("Authorization")) {
      headers.set("Authorization", `Bearer ${user.token}`);
    }
    const response = await originalFetch(input, { ...init, headers });
    if (response.status === 401) {
      clearCurrentUser();
      forgetRememberedUser();
      if (!window.location.pathname.endsWith(LOGIN_PATH)) {
        window.location.replace(LOGIN_PATH);
      }
    }
    return response;
  };

  window.CurrentUser = {
    getCurrentUser,
    setCurrentUser,
    normalizeUser,
    clearCurrentUser,
    getRememberedUser,
    forgetRememberedUser,
    isLoggedIn,
    isTokenUsable,
    getAllowedRolesForPage,
    enforcePageAccess,
    bindCurrentUser,
  };

  if (enforcePageAccess()) {
    if (document.readyState === "loading") {
      document.addEventListener("DOMContentLoaded", () => bindCurrentUser(document));
    } else {
      bindCurrentUser(document);
    }
  }
})();
