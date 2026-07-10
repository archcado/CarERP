/**
 * Current User Management
 * 目前登入者資料共用模組
 * 
 * 所有頁面與 Topbar 使用同一份登入者資訊，確保不同模組不會顯示矛盾的角色
 */

(function () {
  // 定義共用登入者資料常數 Key
  const CURRENT_USER_KEY = "carErpCurrentUser";

  // 預設登入者資料（開發用）
  const DEFAULT_USER = {
    id: "1",
    displayName: "王大明",
    roleName: "系統管理員",
    avatarUrl: "../../assets/images/avatar-default.jpg",
    permissions: []
  };

  /**
   * 獲取目前登入者資料
   * 優先順序：sessionStorage → localStorage → 預設值
   */
  function getCurrentUser() {
    try {
      // 優先檢查 sessionStorage（當前工作階段）
      let userJson = sessionStorage.getItem(CURRENT_USER_KEY);
      if (userJson) {
        return JSON.parse(userJson);
      }

      // 其次檢查 localStorage（長期存儲）
      userJson = localStorage.getItem(CURRENT_USER_KEY);
      if (userJson) {
        return JSON.parse(userJson);
      }

      // 回退至預設值
      return { ...DEFAULT_USER };
    } catch (error) {
      console.error("[CurrentUser] Error parsing user data:", error);
      return { ...DEFAULT_USER };
    }
  }

  /**
   * 設定目前登入者資料
   * @param {Object} user - 使用者物件
   * @param {boolean} persistent - 是否持久化（使用 localStorage）
   */
  function setCurrentUser(user, persistent = false) {
    try {
      const normalizedUser = normalizeUser(user);
      const userJson = JSON.stringify(normalizedUser);

      if (persistent) {
        localStorage.setItem(CURRENT_USER_KEY, userJson);
      } else {
        sessionStorage.setItem(CURRENT_USER_KEY, userJson);
      }

      // 觸發更新事件（供 Topbar 監聽）
      window.dispatchEvent(new CustomEvent("currentUserChanged", { detail: normalizedUser }));
    } catch (error) {
      console.error("[CurrentUser] Error setting user data:", error);
    }
  }

  /**
   * 正規化使用者資料格式
   * 統一不同來源的欄位名稱
   */
  function normalizeUser(user) {
    if (!user) return { ...DEFAULT_USER };

    return {
      id: user.id || user.uid || "",
      displayName: user.displayName || user.name || user.username || "",
      roleName: user.roleName || user.role || "",
      avatarUrl: user.avatarUrl || user.avatar || DEFAULT_USER.avatarUrl,
      permissions: Array.isArray(user.permissions) ? user.permissions : []
    };
  }

  /**
   * 獲取顯示用的姓名
   */
  function getDisplayName(user) {
    const normalized = normalizeUser(user);
    return normalized.displayName || "使用者";
  }

  /**
   * 獲取顯示用的角色
   */
  function getRoleName(user) {
    const normalized = normalizeUser(user);
    return normalized.roleName || "訪客";
  }

  /**
   * 獲取頭像 URL，含 fallback
   */
  function getAvatarUrl(user) {
    const normalized = normalizeUser(user);
    return normalized.avatarUrl || DEFAULT_USER.avatarUrl;
  }

  /**
   * 清除登入者資料（登出）
   */
  function clearCurrentUser() {
    sessionStorage.removeItem(CURRENT_USER_KEY);
    localStorage.removeItem(CURRENT_USER_KEY);
    window.dispatchEvent(new CustomEvent("currentUserChanged", { detail: null }));
  }

  /**
   * 檢查是否已登入
   */
  function isLoggedIn() {
    const user = getCurrentUser();
    return user && user.id && user.displayName;
  }

  /**
   * 綁定 DOM 元素到共用登入者資料
   * 掃描具有 data-current-user-* 屬性的元素並填入資料
   */
  function bindCurrentUser(rootElement = document) {
    const user = getCurrentUser();

    // 綁定姓名
    const nameElements = rootElement.querySelectorAll("[data-current-user-name]");
    nameElements.forEach(el => {
      el.textContent = getDisplayName(user);
    });

    // 綁定角色
    const roleElements = rootElement.querySelectorAll("[data-current-user-role]");
    roleElements.forEach(el => {
      el.textContent = getRoleName(user);
    });

    // 綁定頭像
    const avatarElements = rootElement.querySelectorAll("[data-current-user-avatar]");
    avatarElements.forEach(el => {
      el.src = getAvatarUrl(user);
      el.alt = "使用者頭像：" + getDisplayName(user);
    });

    // 監聽登入者變更事件
    const updateHandler = (event) => {
      const updatedUser = event.detail;
      if (!updatedUser) {
        // 登出
        nameElements.forEach(el => el.textContent = "");
        roleElements.forEach(el => el.textContent = "");
        avatarElements.forEach(el => el.src = DEFAULT_USER.avatarUrl);
      } else {
        // 登入者資料變更
        nameElements.forEach(el => el.textContent = getDisplayName(updatedUser));
        roleElements.forEach(el => el.textContent = getRoleName(updatedUser));
        avatarElements.forEach(el => el.src = getAvatarUrl(updatedUser));
      }
    };

    window.addEventListener("currentUserChanged", updateHandler);
  }

  // 匯出全域 API
  window.CurrentUser = {
    getCurrentUser,
    setCurrentUser,
    normalizeUser,
    getDisplayName,
    getRoleName,
    getAvatarUrl,
    clearCurrentUser,
    isLoggedIn,
    bindCurrentUser
  };

  // 自動綁定 data 屬性（頁面載入時執行一次）
  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", () => bindCurrentUser(document));
  } else {
    bindCurrentUser(document);
  }
})();
