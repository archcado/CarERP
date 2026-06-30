/**
 * Topbar User Component
 * 共用的右側使用者區元件
 * 
 * 所有動態 Topbar 與靜態 Header 都使用同一份元件渲染右側使用者區
 */

(function () {
  /**
   * 產生右側使用者區 HTML
   * @param {Object} user - 使用者物件（來自 CurrentUser.getCurrentUser()）
   * @returns {string} HTML 字串
   */
  function renderTopbarUser(user) {
    if (!user || !window.CurrentUser) {
      return "<!-- User component error -->";
    }

    const displayName = window.CurrentUser.getDisplayName(user);
    const roleName = window.CurrentUser.getRoleName(user);
    const avatarUrl = window.CurrentUser.getAvatarUrl(user);

    // Desktop 版本：通知 + 設定 + 分隔線 + 頭像 + 姓名 + 角色
    const desktopHtml = `
      <div class="erp-topbar-end">
        <!-- Notifications -->
        <button class="erp-topbar-icon-btn" aria-label="通知">
          <span class="material-symbols-outlined" data-icon="notifications">notifications</span>
          <span class="erp-topbar-notification-badge"></span>
        </button>

        <!-- Settings (Desktop only) -->
        <button class="erp-topbar-icon-btn" aria-label="設定">
          <span class="material-symbols-outlined" data-icon="settings">settings</span>
        </button>

        <!-- Divider (Desktop only) -->
        <div class="erp-topbar-divider"></div>

        <!-- User Section (Desktop) -->
        <div class="erp-topbar-user">
          <img
            alt="使用者頭像"
            class="erp-topbar-user-avatar"
            src="${avatarUrl}"
            onerror="this.src='../../assets/images/avatar-default.jpg'"
          />
          <div class="erp-topbar-user-text">
            <p class="erp-topbar-user-name">${escapeHtml(displayName)}</p>
            <p class="erp-topbar-user-role">${escapeHtml(roleName)}</p>
          </div>
        </div>
      </div>
    `;

    return desktopHtml;
  }

  /**
   * 產生行動版使用者區 HTML（簡化版）
   * @param {Object} user - 使用者物件
   * @returns {string} HTML 字串
   */
  function renderTopbarUserMobile(user) {
    if (!user || !window.CurrentUser) {
      return "<!-- User component error -->";
    }

    const avatarUrl = window.CurrentUser.getAvatarUrl(user);

    // Mobile 版本：通知 + 頭像（可選）
    const mobileHtml = `
      <div class="erp-topbar-end">
        <!-- Notifications -->
        <button class="erp-topbar-icon-btn" aria-label="通知">
          <span class="material-symbols-outlined" data-icon="notifications">notifications</span>
          <span class="erp-topbar-notification-badge"></span>
        </button>

        <!-- Avatar (optional, hidden on very small screens) -->
        <img
          alt="使用者頭像"
          class="w-10 h-10 rounded-full object-cover border border-primary-container hidden sm:block"
          src="${avatarUrl}"
          onerror="this.src='../../assets/images/avatar-default.jpg'"
        />
      </div>
    `;

    return mobileHtml;
  }

  /**
   * HTML 跳脫函式（防止 XSS）
   */
  function escapeHtml(text) {
    const map = {
      "&": "&amp;",
      "<": "&lt;",
      ">": "&gt;",
      '"': "&quot;",
      "'": "&#039;"
    };
    return (text || "").replace(/[&<>"']/g, char => map[char]);
  }

  /**
   * 將使用者區插入到指定容器
   * @param {HTMLElement|string} containerSelector - 容器選擇器或元素
   * @param {Object} user - 使用者物件（如果為 null，使用 CurrentUser.getCurrentUser()）
   * @param {boolean} isMobile - 是否用行動版本
   */
  function renderTopbarUserTo(containerSelector, user = null, isMobile = false) {
    if (!window.CurrentUser) {
      console.error("[TopbarUser] CurrentUser module not loaded");
      return;
    }

    const container = typeof containerSelector === "string"
      ? document.querySelector(containerSelector)
      : containerSelector;

    if (!container) {
      console.warn("[TopbarUser] Container not found:", containerSelector);
      return;
    }

    const currentUser = user || window.CurrentUser.getCurrentUser();
    const html = isMobile ? renderTopbarUserMobile(currentUser) : renderTopbarUser(currentUser);
    container.innerHTML = html;
  }

  /**
   * 監聽登入者變更並自動更新所有使用者區
   * 掃描所有具有 data-topbar-user 屬性的容器，自動更新
   */
  function watchCurrentUserChanges() {
    if (!window.CurrentUser) return;

    window.addEventListener("currentUserChanged", (event) => {
      const updatedUser = event.detail;
      
      // 更新所有標記的容器
      document.querySelectorAll("[data-topbar-user]").forEach(container => {
        const isMobile = container.getAttribute("data-topbar-user") === "mobile";
        renderTopbarUserTo(container, updatedUser, isMobile);
      });
    });
  }

  // 匯出全域 API
  window.TopbarUser = {
    renderTopbarUser,
    renderTopbarUserMobile,
    renderTopbarUserTo,
    watchCurrentUserChanges
  };

  // 自動監聽變更
  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", () => watchCurrentUserChanges());
  } else {
    watchCurrentUserChanges();
  }
})();
