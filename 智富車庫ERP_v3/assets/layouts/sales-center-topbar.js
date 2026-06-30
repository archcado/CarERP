(function () {
  const mount = document.querySelector("[data-sales-center-topbar]");
  if (!mount) return;

  const module = mount.getAttribute("data-topbar-module") || "sales";
  const fileName =
    window.location.pathname.split("/").pop() || "sales-center.html";

  // 移除硬編碼的 role 與 username，改用共用 CurrentUser 資料
  const MODULE_CONFIG = {
    sales: {
      defaultPage: "staff",
      mobileLabel: "業務中心",
      pages: {
        "sales-center.html": "staff",
        "customer-distribute.html": "distribute",
        "personal-sales-funnel.html": "funnel",
      },
      items: [
        { page: "staff", href: "sales-center.html", label: "業務人員管理" },
        {
          page: "distribute",
          href: "customer-distribute.html",
          label: "客戶分配",
        },
        {
          page: "funnel",
          href: "personal-sales-funnel.html",
          label: "銷售漏斗分析",
        },
      ],
    },
    accounting: {
      defaultPage: "accounting",
      mobileLabel: "帳務管理",
      pages: {
        "accounting-management.html": "accounting",
        "procurement-management.html": "procurement",
      },
      items: [
        {
          page: "accounting",
          href: "accounting-management.html",
          label: "銷售帳務",
        },
        {
          page: "procurement",
          href: "procurement-management.html",
          label: "採購帳務",
        },
      ],
    },
  };

  const config = MODULE_CONFIG[module] || MODULE_CONFIG.sales;
  const activePage = config.pages[fileName] || config.defaultPage;

  const mode = mount.getAttribute("data-sales-center-topbar");
  const headerClass =
    mode === "fixed"
      ? "erp-topbar bg-sidebar-bg border-b border-primary-container w-full h-[70px] shrink-0 z-40 shadow-[0_8px_20px_-12px_rgba(20,8,4,0.45)] flex items-center px-4 md:px-6 lg:px-margin-desktop sticky top-0"
      : "erp-topbar bg-sidebar-bg border-b border-primary-container w-full h-[70px] shrink-0 z-40 shadow-[0_8px_20px_-12px_rgba(20,8,4,0.45)] flex items-center px-4 md:px-6 lg:px-margin-desktop";

  const activeClass =
    "flex items-center h-full text-on-primary font-bold border-b-2 border-gold-accent pb-1 font-label-md text-label-md whitespace-nowrap flex-shrink-0";
  const inactiveClass =
    "flex items-center h-full text-on-primary-container hover:text-gold-accent transition-colors font-label-md text-label-md cursor-pointer active:scale-95 border-b-2 border-transparent whitespace-nowrap flex-shrink-0";

  const linkClass = (page) =>
    activePage === page ? activeClass : inactiveClass;

  const navMarkup = config.items
    .map(
      ({ page, href, label }) =>
        `<a class="${linkClass(page)}" href="${href}">${label}</a>`,
    )
    .join("");

  mount.outerHTML = `
    <header class="${headerClass}">
      <div class="erp-topbar-inner">

        <!-- Start: Module Navigation + Mobile Title -->
        <div class="erp-topbar-start">
          <!-- Desktop: Module tabs -->
          <div class="hidden lg:flex h-full min-w-0 flex-1 overflow-x-auto">
            <nav class="erp-topbar-nav gap-8">
              ${navMarkup}
            </nav>
          </div>

          <!-- Mobile: Sidebar toggle + Module name -->
          <div class="lg:hidden flex items-center min-w-0 gap-2">
            <button
              type="button"
              class="erp-mobile-menu-button text-on-primary-container hover:text-gold-accent hover:bg-primary-container active:scale-95"
              data-sidebar-toggle
              aria-label="開啟主選單"
              aria-expanded="false"
              aria-controls="erp-sidebar"
            >
              <span class="material-symbols-outlined" data-icon="menu">menu</span>
            </button>
            <span class="font-label-md text-label-md text-on-primary whitespace-nowrap">${config.mobileLabel}</span>
          </div>
        </div>

        <!-- End: Notifications + Settings + User -->
        <div class="erp-topbar-end">
          <!-- Notifications -->
          <button class="erp-topbar-icon-btn" aria-label="通知">
            <span class="material-symbols-outlined" data-icon="notifications">notifications</span>
            <span class="erp-topbar-notification-badge"></span>
          </button>

          <!-- Settings (Desktop only) -->
          <button class="erp-topbar-icon-btn hidden lg:flex" aria-label="設定">
            <span class="material-symbols-outlined" data-icon="settings">settings</span>
          </button>

          <!-- Divider (Desktop only) -->
          <div class="erp-topbar-divider hidden lg:block"></div>

          <!-- User Section (Desktop only) -->
          <div class="erp-topbar-user hidden lg:flex">
            <img
              alt="使用者頭像"
              class="erp-topbar-avatar"
              data-current-user-avatar
              src="../../assets/images/avatar-default.jpg"
            />
            <div class="erp-topbar-user-text">
              <span class="erp-topbar-user-name" data-current-user-name></span>
              <span class="erp-topbar-user-role" data-current-user-role></span>
            </div>
          </div>
        </div>

      </div>
    </header>
  `;

  // 改用 template + replaceWith 方式建立新 Header 並立即綁定 Current User
  const template = document.createElement("template");
  template.innerHTML = mount.outerHTML.trim();

  const newHeader = template.content.firstElementChild;

  if (!newHeader) {
    return;
  }

  mount.replaceWith(newHeader);

  // 直接綁定 Current User 資料，不使用 setTimeout
  if (
    window.CurrentUser &&
    typeof window.CurrentUser.bindCurrentUser === "function"
  ) {
    window.CurrentUser.bindCurrentUser(newHeader);
  }
})();
