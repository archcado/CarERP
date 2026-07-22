(function () {
  "use strict";

  const mount = document.querySelector("[data-sales-center-topbar]");
  if (!mount) return;

  const module = mount.getAttribute("data-topbar-module") || "sales";
  const fileName =
    window.location.pathname.split("/").pop() || "sales-center.html";
  const currentParams = new URLSearchParams(window.location.search);
  const currentUserRole = window.CurrentUser?.getCurrentUser()?.role || "";

  function buildModuleHref(href, params = currentParams) {
    if (module !== "sales") return href;
    const target = new URL(href, window.location.href);
    const period = params.get("period");
    const from = params.get("from");
    const to = params.get("to");
    if (/^\d{4}-\d{2}-\d{2}$/.test(from || "") && /^\d{4}-\d{2}-\d{2}$/.test(to || "")) {
      target.searchParams.set("from", from);
      target.searchParams.set("to", to);
    }
    else if (/^\d{4}-(0[1-9]|1[0-2])$/.test(period || "")) {
      target.searchParams.set("period", period);
    }
    if (params.get("demo") === "1") {
      target.searchParams.set("demo", "1");
    }
    return `${target.pathname.split("/").pop()}${target.search}`;
  }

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
          roles: ["ADMIN"],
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
    .filter(({ roles }) => !roles || roles.includes(currentUserRole))
    .map(
      ({ page, href, label }) =>
        `<a class="${linkClass(page)}" href="${buildModuleHref(href)}" data-sales-module-link data-base-href="${href}">${label}</a>`,
    )
    .join("");

  const headerMarkup = `
    <header class="${headerClass}">
      <div class="erp-topbar-inner">
        <div class="erp-topbar-start">
          <div class="hidden lg:flex h-full min-w-0 flex-1 overflow-x-auto">
            <nav class="erp-topbar-nav gap-8">
              ${navMarkup}
            </nav>
          </div>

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

        <div class="erp-topbar-end">
          <!-- TODO: Restore the notification trigger when the notification center is implemented. -->
          <div class="erp-topbar-settings" data-user-settings>
            <button
              type="button"
              class="erp-topbar-icon-btn"
              data-user-settings-trigger="gear"
              aria-label="個人設定"
            >
              <span class="material-symbols-outlined" data-icon="settings">settings</span>
            </button>

            <div class="erp-topbar-divider hidden lg:block"></div>

            <button
              type="button"
              class="erp-topbar-user hidden lg:flex"
              data-user-settings-trigger="user"
              aria-label="開啟個人設定"
            >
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
            </button>
          </div>
        </div>
      </div>
    </header>
  `;

  const template = document.createElement("template");
  template.innerHTML = headerMarkup.trim();
  const newHeader = template.content.firstElementChild;
  if (!newHeader) return;

  mount.replaceWith(newHeader);

  window.addEventListener("sales-range-change", (event) => {
    const range = event.detail;
    if (!range?.from || !range?.to) return;
    const params = new URLSearchParams(window.location.search);
    params.delete("period");
    params.set("from", range.from);
    params.set("to", range.to);
    newHeader.querySelectorAll("[data-sales-module-link]").forEach((link) => {
      link.href = buildModuleHref(link.dataset.baseHref, params);
    });
  });

  if (
    window.CurrentUser &&
    typeof window.CurrentUser.bindCurrentUser === "function"
  ) {
    window.CurrentUser.bindCurrentUser(newHeader);
  }

  if (
    window.UserSettingsMenu &&
    typeof window.UserSettingsMenu.init === "function"
  ) {
    window.UserSettingsMenu.init(newHeader);
  }
})();
