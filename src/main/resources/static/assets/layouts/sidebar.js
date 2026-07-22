(function () {
  const INACTIVE_LINK_CLASS =
    "flex items-center px-4 py-3 rounded text-outline-variant hover:text-on-primary hover:bg-primary-container transition-colors group";
  const ACTIVE_LINK_CLASS =
    "flex items-center px-4 py-3 rounded border-l-4 border-gold-accent text-on-primary font-bold bg-primary-container relative left-[-12px] pl-[28px] w-[calc(100%+12px)] transition-all";
  const INACTIVE_ICON_CLASS =
    "material-symbols-outlined mr-3 text-on-primary-container group-hover:text-gold-accent";
  const ACTIVE_ICON_CLASS = "material-symbols-outlined mr-3 text-gold-accent";
  const MOBILE_BREAKPOINT = 1024;
  const SIDEBAR_OPEN_CLASS = "is-open";
  const OVERLAY_VISIBLE_CLASS = "is-visible";
  const BODY_LOCK_CLASS = "erp-sidebar-lock-scroll";

  const ERP_ROUTES = Object.freeze({
    dashboard: "../dashboard/dashboard.html",
    vehicleManagement: "../vehicle-management/vehicle-management.html",
    customerManagement: "../customer-management/customer-management.html",
    orderManagement: "../order-management/order-management.html",
    salesCenter: "../sales-center/sales-center.html",
    salesWorkspace: "../sales-center/salesperson-customers.html",
    accountingManagement: "../accounting-management/accounting-management.html",
    vehicleRegistry: "../vehicle-registry/vehicle-registry.html",
    documentManagement: "../document-management/document-management.html",
    accountManagement: "../user-management/account-management.html",
  });

  const PAGE_KEYS = Object.freeze({
    dashboard: "dashboard",
    vehicle: "vehicle",
    customer: "customer",
    order: "order",
    sales: "sales",
    accounting: "accounting",
    registry: "registry",
    document: "document",
    accountManagement: "accountmanagement",
  });

  const SIDEBAR_MARKUP = `
<!-- Sidebar Navigation -->
<aside
  id="erp-sidebar"
  class="erp-sidebar fixed left-0 top-0 h-full w-[250px] bg-sidebar-bg z-[60] flex flex-col shadow-lg transition-all duration-300 ease-in-out"
>
  <!-- Logo -->
  <div class="px-6 py-8">
    <h1 class="font-headline-md text-headline-md font-bold text-on-primary">
      智富車庫 ERP
    </h1>
  </div>

  <!-- Navigation -->
  <nav class="flex-1 mt-4 flex flex-col gap-1 px-3">
    <a data-sidebar-page="${PAGE_KEYS.dashboard}" data-sidebar-href="${ERP_ROUTES.dashboard}" href="${ERP_ROUTES.dashboard}">
      <span class="material-symbols-outlined">dashboard</span>
      <span class="font-label-md text-label-md">儀表板</span>
    </a>
    <a data-sidebar-roles="ADMIN,ACCOUNTING,SALES" data-sidebar-page="${PAGE_KEYS.vehicle}" data-sidebar-href="${ERP_ROUTES.vehicleManagement}" href="${ERP_ROUTES.vehicleManagement}">
      <span class="material-symbols-outlined">directions_car</span>
      <span class="font-label-md text-label-md">車輛管理</span>
    </a>
    <a data-sidebar-roles="ADMIN,SALES" data-sidebar-page="${PAGE_KEYS.customer}" data-sidebar-href="${ERP_ROUTES.customerManagement}" href="${ERP_ROUTES.customerManagement}">
      <span class="material-symbols-outlined">group</span>
      <span class="font-label-md text-label-md">客戶管理</span>
    </a>
    <a data-sidebar-roles="ADMIN,ACCOUNTING,SALES" data-sidebar-page="${PAGE_KEYS.order}" data-sidebar-href="${ERP_ROUTES.orderManagement}" href="${ERP_ROUTES.orderManagement}">
      <span class="material-symbols-outlined">receipt_long</span>
      <span class="font-label-md text-label-md">訂單管理</span>
    </a>
    <a data-sidebar-roles="ADMIN,SALES" data-sidebar-page="${PAGE_KEYS.sales}" data-sidebar-href="${ERP_ROUTES.salesCenter}" href="${ERP_ROUTES.salesCenter}">
      <span class="material-symbols-outlined">badge</span>
      <span class="font-label-md text-label-md">業務中心</span>
    </a>
    <a data-sidebar-roles="ADMIN,ACCOUNTING" data-sidebar-page="${PAGE_KEYS.accounting}" data-sidebar-href="${ERP_ROUTES.accountingManagement}" href="${ERP_ROUTES.accountingManagement}">
      <span class="material-symbols-outlined">shopping_cart</span>
      <span class="font-label-md text-label-md">帳務管理</span>
    </a>
    <a data-sidebar-roles="ADMIN,ACCOUNTING,SALES" data-sidebar-page="${PAGE_KEYS.registry}" data-sidebar-href="${ERP_ROUTES.vehicleRegistry}" href="${ERP_ROUTES.vehicleRegistry}">
      <span class="material-symbols-outlined">credit_card</span>
      <span class="font-label-md text-label-md">車籍資料</span>
    </a>
    <a data-sidebar-roles="ADMIN,ACCOUNTING,SALES" data-sidebar-page="${PAGE_KEYS.document}" data-sidebar-href="${ERP_ROUTES.documentManagement}" href="${ERP_ROUTES.documentManagement}">
      <span class="material-symbols-outlined">folder_open</span>
      <span class="font-label-md text-label-md">文件管理</span>
    </a>
    <a data-sidebar-roles="ADMIN" data-sidebar-page="${PAGE_KEYS.accountManagement}" data-sidebar-href="${ERP_ROUTES.accountManagement}" href="${ERP_ROUTES.accountManagement}">
      <span class="material-symbols-outlined">settings</span>
      <span class="font-label-md text-label-md">帳號管理</span>
    </a>
  </nav>

  <!-- Footer -->
  <div class="p-6 border-t border-primary-container">
    <div class="text-on-primary-container text-xs space-y-1">
      <div>系統版本 v1.0.0</div>
      <div>智富車庫</div>
    </div>
  </div>
</aside>`;

  function resolvePageUrl(path) {
    return new URL(path, window.location.href).href;
  }

  function inferCurrentPage() {
    const path = window.location.pathname.replace(/\\/g, "/").toLowerCase();
    const filename = path.split("/").pop() || "";

    const exactMatches = {
      "dashboard.html": "dashboard",
      "vehicle-management.html": "vehicle",
      "customer-management.html": "customer",
      "order-management.html": "order",
      "sales-center.html": "sales",
      "accounting-management.html": "accounting",
      "document-management.html": "document",
      "vehicle-registry.html": "registry",
      "account-management.html": PAGE_KEYS.accountManagement,
    };

    if (exactMatches[filename]) {
      return exactMatches[filename];
    }

    if (path.includes("/dashboard/")) return "dashboard";
    if (path.includes("/vehicle-management/")) return "vehicle";
    if (path.includes("/customer-management/")) return "customer";
    if (path.includes("/order-management/")) return "order";
    if (path.includes("/sales-center/")) return "sales";
    if (path.includes("/accounting-management/")) return "accounting";
    if (path.includes("/document-management/")) return "document";
    if (path.includes("/vehicle-registry/")) return "registry";
    if (path.includes("/user-management/")) return PAGE_KEYS.accountManagement;

    return "";
  }

  function applyActiveState(container) {
    const currentUser = window.CurrentUser?.getCurrentUser();
    const role = currentUser?.role || "";
    const currentPage =
      inferCurrentPage() ||
      window.currentPage ||
      container.dataset.currentPage ||
      "";
    container.querySelectorAll("[data-sidebar-page]").forEach((link) => {
      const allowedRoles = (link.dataset.sidebarRoles || "ADMIN,ACCOUNTING,SALES").split(",");
      if (!allowedRoles.includes(role)) {
        link.remove();
        return;
      }
      const icon = link.querySelector(".material-symbols-outlined");
      const isActive = link.dataset.sidebarPage === currentPage;

      link.className = isActive ? ACTIVE_LINK_CLASS : INACTIVE_LINK_CLASS;
      const href =
        role === "SALES" && link.dataset.sidebarPage === PAGE_KEYS.sales
          ? ERP_ROUTES.salesWorkspace
          : link.dataset.sidebarHref;
      link.href = resolvePageUrl(href);

      if (icon) {
        icon.className = isActive ? ACTIVE_ICON_CLASS : INACTIVE_ICON_CLASS;
        if (isActive) {
          icon.style.fontVariationSettings = '"FILL" 1';
        } else {
          icon.style.removeProperty("font-variation-settings");
        }
      }
    });
  }

  function mountSidebar(markup) {
    document.querySelectorAll("[data-sidebar]").forEach((container) => {
      container.innerHTML = markup;
      applyActiveState(container);
    });
  }

  function isMobileViewport() {
    return window.innerWidth < MOBILE_BREAKPOINT;
  }

  function ensureOverlay() {
    let overlay = document.getElementById("erp-sidebar-overlay");
    if (!overlay) {
      overlay = document.createElement("div");
      overlay.id = "erp-sidebar-overlay";
      overlay.className = "erp-sidebar-overlay";
      document.body.appendChild(overlay);
    }
    return overlay;
  }

  function syncToggleState(isExpanded) {
    document.querySelectorAll("[data-sidebar-toggle]").forEach((button) => {
      button.setAttribute("aria-controls", "erp-sidebar");
      button.setAttribute("aria-expanded", isExpanded ? "true" : "false");
    });
  }

  function initMobileDrawer() {
    const sidebar = document.getElementById("erp-sidebar");
    if (!sidebar) return;
    if (document.body.dataset.erpSidebarInit === "true") return;
    document.body.dataset.erpSidebarInit = "true";

    const overlay = ensureOverlay();

    function openSidebar() {
      if (!isMobileViewport()) return;
      sidebar.classList.add(SIDEBAR_OPEN_CLASS);
      overlay.classList.add(OVERLAY_VISIBLE_CLASS);
      document.body.classList.add(BODY_LOCK_CLASS);
      syncToggleState(true);
    }

    function closeSidebar() {
      sidebar.classList.remove(SIDEBAR_OPEN_CLASS);
      overlay.classList.remove(OVERLAY_VISIBLE_CLASS);
      document.body.classList.remove(BODY_LOCK_CLASS);
      syncToggleState(false);
    }

    function toggleSidebar() {
      if (!isMobileViewport()) return;
      if (sidebar.classList.contains(SIDEBAR_OPEN_CLASS)) {
        closeSidebar();
        return;
      }
      openSidebar();
    }

    sidebar.addEventListener("click", (event) => {
      const link = event.target.closest("a[data-sidebar-page][data-sidebar-href]");
      if (!link) {
        return;
      }

      const isModifiedClick =
        event.ctrlKey ||
        event.metaKey ||
        event.shiftKey ||
        event.altKey ||
        event.button !== 0;

      if (isModifiedClick) {
        return;
      }

      if (!isMobileViewport()) {
        return;
      }

      closeSidebar();
    });

    document.addEventListener("click", (event) => {
      const toggleButton = event.target.closest("[data-sidebar-toggle]");
      if (toggleButton) {
        toggleSidebar();
      }
    });

    overlay.addEventListener("click", () => {
      closeSidebar();
    });

    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape") {
        closeSidebar();
      }
    });

    window.addEventListener("resize", () => {
      if (!isMobileViewport()) {
        closeSidebar();
      }
    });

    window.erpSidebar = {
      open: openSidebar,
      close: closeSidebar,
      toggle: toggleSidebar,
      isOpen: () => sidebar.classList.contains(SIDEBAR_OPEN_CLASS),
    };

    closeSidebar();
  }

  mountSidebar(SIDEBAR_MARKUP);
  initMobileDrawer();
})();
