(function () {
  const mount = document.querySelector("[data-sales-center-topbar]");
  if (!mount) return;

  const module = mount.getAttribute("data-topbar-module") || "sales";
  const fileName =
    window.location.pathname.split("/").pop() || "sales-center.html";
  const MODULE_CONFIG = {
    sales: {
      defaultPage: "staff",
      role: "業務主管",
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
      role: "財務主管",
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
  const userRole = mount.getAttribute("data-topbar-role") || config.role;
  const userName = mount.getAttribute("data-topbar-user") || "王大明";

  const mode = mount.getAttribute("data-sales-center-topbar");
  const headerClass =
    mode === "fixed"
      ? "bg-sidebar-bg border-b border-primary-container w-full h-[70px] shrink-0 z-40 shadow-[0_8px_20px_-12px_rgba(20,8,4,0.45)] flex items-center"
      : "bg-sidebar-bg border-b border-primary-container w-full h-[70px] shrink-0 z-40 shadow-[0_8px_20px_-12px_rgba(20,8,4,0.45)] flex items-center";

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
      <div class="hidden lg:flex h-[70px] justify-between items-center px-margin-desktop">
        <div class="flex items-center h-full min-w-0 flex-1 overflow-x-auto erp-topbar-nav">
          <nav class="flex h-full gap-8 min-w-max whitespace-nowrap">
            ${navMarkup}
          </nav>
        </div>
        <div class="ml-auto flex items-center justify-end gap-4 pl-4">
          <button class="text-on-primary-container hover:text-gold-accent transition-colors p-2 rounded-full hover:bg-primary-container relative">
            <span class="material-symbols-outlined" data-icon="notifications">notifications</span>
            <span class="absolute top-1.5 right-1.5 w-2 h-2 bg-error rounded-full"></span>
          </button>
          <button class="text-on-primary-container hover:text-gold-accent transition-colors p-2 rounded-full hover:bg-primary-container">
            <span class="material-symbols-outlined" data-icon="settings">settings</span>
          </button>
          <div class="h-8 w-px bg-primary-container"></div>
          <div class="flex items-center gap-3">
            <img
              alt="使用者頭像"
              class="w-10 h-10 rounded-full object-cover border border-primary-container"
              src="../../assets/images/avatar-default.jpg"
            />
            <div class="text-left hidden md:block">
              <p class="font-label-md text-label-md text-on-primary">${userName}</p>
              <p class="font-label-sm text-label-sm text-on-primary-container">${userRole}</p>
            </div>
          </div>
        </div>
      </div>

      <div class="lg:hidden">
        <div class="h-[70px] flex items-center justify-between px-4 md:px-6">
          <div class="flex items-center min-w-0 gap-2">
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
            <span class="erp-mobile-topbar-brand font-label-md text-label-md text-on-primary">智富車庫 ERP</span>
          </div>
          <div class="ml-auto flex items-center justify-end gap-2">
            <button class="text-on-primary-container hover:text-gold-accent transition-colors p-2 rounded-full hover:bg-primary-container relative">
              <span class="material-symbols-outlined" data-icon="notifications">notifications</span>
              <span class="absolute top-1.5 right-1.5 w-2 h-2 bg-error rounded-full"></span>
            </button>
            <button class="text-on-primary-container hover:text-gold-accent transition-colors p-2 rounded-full hover:bg-primary-container">
              <span class="material-symbols-outlined" data-icon="settings">settings</span>
            </button>
          </div>
        </div>
        <div class="erp-topbar-nav border-t border-primary-container px-4 md:px-6">
          <nav class="flex h-[48px] items-center gap-6 min-w-max whitespace-nowrap">
            ${navMarkup}
          </nav>
        </div>
      </div>
    </header>
  `;
})();
