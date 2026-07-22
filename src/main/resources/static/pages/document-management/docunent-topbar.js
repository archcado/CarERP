(function () {
  "use strict";

  const mount = document.querySelector("[data-document-topbar]");
  if (!mount) return;

  const fileName =
    window.location.pathname.split("/").pop() || "document-management.html";
  const pages = {
    "document-management.html": "sales",
    "document-get-management.html": "get",
  };
  const activePage = pages[fileName] || "sales";
  const mode = mount.getAttribute("data-document-topbar");
  const headerClass =
    mode === "fixed"
      ? "erp-topbar bg-sidebar-bg border-b border-primary-container w-full min-h-[70px] shrink-0 z-40 shadow-[0_8px_20px_-12px_rgba(20,8,4,0.45)] flex items-center px-4 md:px-6 lg:px-margin-desktop sticky top-0 py-3 lg:py-0"
      : "erp-topbar bg-sidebar-bg border-b border-primary-container w-full min-h-[70px] shrink-0 z-40 shadow-[0_8px_20px_-12px_rgba(20,8,4,0.45)] flex items-center px-4 md:px-6 lg:px-margin-desktop py-3 lg:py-0";
  const activeClass =
    "flex items-center h-full text-on-primary font-bold border-b-2 border-gold-accent pb-1 font-label-md text-label-md whitespace-nowrap flex-shrink-0";
  const inactiveClass =
    "flex items-center h-full text-on-primary-container hover:text-gold-accent transition-colors font-label-md text-label-md cursor-pointer active:scale-95 border-b-2 border-transparent whitespace-nowrap flex-shrink-0";
  const mobileActiveClass =
    "inline-flex items-center justify-center rounded-full bg-primary text-on-primary px-4 py-2 text-sm font-semibold whitespace-nowrap shadow-sm";
  const mobileInactiveClass =
    "inline-flex items-center justify-center rounded-full border border-primary-container/70 bg-transparent text-on-primary-container px-4 py-2 text-sm font-medium whitespace-nowrap hover:text-gold-accent hover:border-gold-accent/60 transition-colors";
  const linkClass = (page) =>
    activePage === page ? activeClass : inactiveClass;
  const mobileLinkClass = (page) =>
    activePage === page ? mobileActiveClass : mobileInactiveClass;

  const headerMarkup = `
    <header class="${headerClass}">
      <div class="erp-topbar-inner">
        <div class="erp-topbar-start min-w-0 flex-1">
          <div class="hidden lg:flex h-full min-w-0 flex-1 overflow-x-auto">
            <nav class="erp-topbar-nav gap-8">
              <a class="${linkClass("sales")}" href="document-management.html">售車合約</a>
              <a class="${linkClass("get")}" href="document-get-management.html">收車合約</a>
            </nav>
          </div>

          <div class="lg:hidden flex min-w-0 flex-1 items-center gap-3">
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
            <nav class="flex min-w-0 flex-1 items-center gap-2 overflow-x-auto">
              <a class="${mobileLinkClass("sales")}" href="document-management.html">售車合約</a>
              <a class="${mobileLinkClass("get")}" href="document-get-management.html">收車合約</a>
            </nav>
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
