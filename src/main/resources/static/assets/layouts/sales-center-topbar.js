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

  const headerMarkup = `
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

          <div class="erp-topbar-settings" data-user-settings>
            <button
              type="button"
              class="erp-topbar-icon-btn"
              data-user-settings-trigger="gear"
              aria-label="個人設定"
              aria-haspopup="menu"
              aria-expanded="false"
            >
              <span class="material-symbols-outlined" data-icon="settings">settings</span>
            </button>

            <!-- Divider (Desktop only) -->
            <div class="erp-topbar-divider hidden lg:block"></div>

            <!-- User Section (Desktop only) -->
            <button
              type="button"
              class="erp-topbar-user hidden lg:flex"
              data-user-settings-trigger="user"
              aria-label="開啟個人設定"
              aria-haspopup="menu"
              aria-expanded="false"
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

            <div class="erp-user-settings-menu" data-user-settings-menu role="menu" hidden>
              <button type="button" class="erp-user-settings-menu-item" data-user-settings-action="profile" role="menuitem">
                個人資料
              </button>
              <button type="button" class="erp-user-settings-menu-item" data-user-settings-action="password" role="menuitem">
                修改密碼
              </button>
              <button type="button" class="erp-user-settings-menu-item erp-user-settings-menu-item-danger" data-user-settings-action="logout" role="menuitem">
                登出
              </button>
            </div>
          </div>
        </div>

      </div>

      <div class="erp-user-settings-modal-root" data-user-settings-modals>
        <div class="erp-user-settings-modal" data-user-settings-modal="profile" role="dialog" aria-modal="true" aria-labelledby="erp-user-profile-modal-title" hidden>
          <div class="erp-user-settings-modal-panel">
            <div class="erp-user-settings-modal-header">
              <h2 class="erp-user-settings-modal-title" id="erp-user-profile-modal-title">個人資料</h2>
              <button type="button" class="erp-user-settings-modal-close" data-close-modal aria-label="關閉">
                <span class="material-symbols-outlined" data-icon="close">close</span>
              </button>
            </div>
            <dl class="erp-user-settings-profile-list">
              <div class="erp-user-settings-profile-item">
                <dt>姓名</dt>
                <dd data-profile-field="name">—</dd>
              </div>
              <div class="erp-user-settings-profile-item">
                <dt>帳號</dt>
                <dd data-profile-field="account">—</dd>
              </div>
              <div class="erp-user-settings-profile-item">
                <dt>角色</dt>
                <dd data-profile-field="role">—</dd>
              </div>
              <div class="erp-user-settings-profile-item">
                <dt>Email</dt>
                <dd data-profile-field="email">—</dd>
              </div>
              <div class="erp-user-settings-profile-item">
                <dt>員工編號</dt>
                <dd data-profile-field="employeeCode">—</dd>
              </div>
            </dl>
            <div class="erp-user-settings-modal-actions">
              <button type="button" class="erp-btn-secondary is-md" data-close-modal>關閉</button>
            </div>
          </div>
        </div>

        <div class="erp-user-settings-modal" data-user-settings-modal="password" role="dialog" aria-modal="true" aria-labelledby="erp-user-password-modal-title" hidden>
          <div class="erp-user-settings-modal-panel">
            <div class="erp-user-settings-modal-header">
              <h2 class="erp-user-settings-modal-title" id="erp-user-password-modal-title">修改密碼</h2>
              <button type="button" class="erp-user-settings-modal-close" data-close-modal aria-label="關閉">
                <span class="material-symbols-outlined" data-icon="close">close</span>
              </button>
            </div>
            <form data-password-form novalidate>
              <div class="erp-user-settings-form-grid">
                <label class="erp-user-settings-form-label" for="erpCurrentPassword">
                  目前密碼
                  <input id="erpCurrentPassword" name="currentPassword" type="password" autocomplete="current-password" />
                </label>
                <label class="erp-user-settings-form-label" for="erpNewPassword">
                  新密碼
                  <input id="erpNewPassword" name="newPassword" type="password" autocomplete="new-password" />
                </label>
                <label class="erp-user-settings-form-label" for="erpConfirmPassword">
                  確認新密碼
                  <input id="erpConfirmPassword" name="confirmPassword" type="password" autocomplete="new-password" />
                </label>
              </div>
              <p class="erp-user-settings-form-message" data-password-message aria-live="polite"></p>
              <div class="erp-user-settings-modal-actions">
                <button type="button" class="erp-btn-secondary is-md" data-close-modal>取消</button>
                <button type="submit" class="erp-btn-primary is-md">確認修改</button>
              </div>
            </form>
          </div>
        </div>
      </div>
    </header>
  `;

  const template = document.createElement("template");
  template.innerHTML = headerMarkup.trim();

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

  const settingsRoot = newHeader.querySelector("[data-user-settings]");
  const settingsMenu = newHeader.querySelector("[data-user-settings-menu]");
  const settingsTriggers = Array.from(
    newHeader.querySelectorAll("[data-user-settings-trigger]"),
  );
  const profileModal = newHeader.querySelector(
    '[data-user-settings-modal="profile"]',
  );
  const passwordModal = newHeader.querySelector(
    '[data-user-settings-modal="password"]',
  );
  const passwordForm = newHeader.querySelector("[data-password-form]");
  const passwordMessage = newHeader.querySelector("[data-password-message]");
  const profileFields = {
    name: newHeader.querySelector('[data-profile-field="name"]'),
    account: newHeader.querySelector('[data-profile-field="account"]'),
    role: newHeader.querySelector('[data-profile-field="role"]'),
    email: newHeader.querySelector('[data-profile-field="email"]'),
    employeeCode: newHeader.querySelector('[data-profile-field="employeeCode"]'),
  };

  if (!settingsRoot || !settingsMenu || !profileModal || !passwordModal) {
    return;
  }

  const loginUrl = "../login/login.html";

  function setMenuState(open) {
    settingsMenu.hidden = !open;
    settingsTriggers.forEach((trigger) => {
      trigger.setAttribute("aria-expanded", open ? "true" : "false");
    });
  }

  function closeMenu() {
    setMenuState(false);
  }

  function toggleMenu() {
    setMenuState(settingsMenu.hidden);
  }

  function getCurrentUserData() {
    const rawUser =
      window.CurrentUser &&
      typeof window.CurrentUser.getCurrentUser === "function"
        ? window.CurrentUser.getCurrentUser()
        : {};
    const normalizedUser =
      window.CurrentUser &&
      typeof window.CurrentUser.normalizeUser === "function"
        ? window.CurrentUser.normalizeUser(rawUser)
        : rawUser;
    return { rawUser, normalizedUser };
  }

  function pickUserField(user, keys) {
    for (const key of keys) {
      const value = user && user[key];
      if (value !== undefined && value !== null && String(value).trim() !== "") {
        return String(value).trim();
      }
    }
    return "—";
  }

  function updateProfileModal() {
    const { rawUser, normalizedUser } = getCurrentUserData();
    const composedUser = { ...rawUser, ...normalizedUser };

    if (profileFields.name) {
      profileFields.name.textContent = pickUserField(composedUser, [
        "displayName",
        "name",
        "fullName",
      ]);
    }

    if (profileFields.account) {
      profileFields.account.textContent = pickUserField(composedUser, [
        "account",
        "username",
        "userName",
        "loginAccount",
        "id",
      ]);
    }

    if (profileFields.role) {
      profileFields.role.textContent = pickUserField(composedUser, [
        "roleName",
        "role",
        "roleTitle",
      ]);
    }

    if (profileFields.email) {
      profileFields.email.textContent = pickUserField(composedUser, [
        "email",
        "mail",
      ]);
    }

    if (profileFields.employeeCode) {
      profileFields.employeeCode.textContent = pickUserField(composedUser, [
        "employeeCode",
        "employeeNo",
        "employeeId",
      ]);
    }
  }

  function setPasswordMessage(message, type) {
    if (!passwordMessage) return;

    passwordMessage.textContent = message;
    passwordMessage.classList.remove(
      "is-error",
      "is-success",
    );

    if (type === "error") {
      passwordMessage.classList.add("is-error");
    }

    if (type === "success") {
      passwordMessage.classList.add("is-success");
    }
  }

  function resetPasswordForm() {
    if (passwordForm) {
      passwordForm.reset();
    }
    setPasswordMessage("", "");
  }

  function openModal(modal) {
    closeMenu();
    modal.hidden = false;
    document.body.classList.add("erp-modal-open");

    if (modal === profileModal) {
      updateProfileModal();
    }

    if (modal === passwordModal) {
      resetPasswordForm();
    }
  }

  function closeModal(modal) {
    modal.hidden = true;
    const hasOpenedModal = [profileModal, passwordModal].some(
      (element) => !element.hidden,
    );

    if (!hasOpenedModal) {
      document.body.classList.remove("erp-modal-open");
    }
  }

  function closeAllModals() {
    closeModal(profileModal);
    closeModal(passwordModal);
  }

  settingsTriggers.forEach((trigger) => {
    trigger.addEventListener("click", (event) => {
      event.stopPropagation();
      toggleMenu();
    });
  });

  settingsMenu.addEventListener("click", (event) => {
    const target = event.target;
    if (!(target instanceof Element)) return;

    const actionTarget = target.closest("[data-user-settings-action]");
    if (!actionTarget) return;

    const action = actionTarget.getAttribute("data-user-settings-action");

    if (action === "profile") {
      openModal(profileModal);
      return;
    }

    if (action === "password") {
      openModal(passwordModal);
      return;
    }

    if (action === "logout") {
      if (
        window.CurrentUser &&
        typeof window.CurrentUser.clearCurrentUser === "function"
      ) {
        window.CurrentUser.clearCurrentUser();
      }
      window.location.href = loginUrl;
    }
  });

  document.addEventListener("click", (event) => {
    const target = event.target;
    if (!(target instanceof Element)) {
      closeMenu();
      return;
    }

    if (!settingsRoot.contains(target)) {
      closeMenu();
    }
  });

  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") return;

    const openedModal = [passwordModal, profileModal].find(
      (modal) => !modal.hidden,
    );

    if (openedModal) {
      closeModal(openedModal);
      return;
    }

    closeMenu();
  });

  [profileModal, passwordModal].forEach((modal) => {
    modal.addEventListener("click", (event) => {
      if (event.target === modal) {
        closeModal(modal);
      }
    });
  });

  Array.from(newHeader.querySelectorAll("[data-close-modal]")).forEach(
    (button) => {
      button.addEventListener("click", () => {
        closeAllModals();
      });
    },
  );

  if (passwordForm) {
    passwordForm.addEventListener("submit", (event) => {
      event.preventDefault();

      const formData = new FormData(passwordForm);
      const currentPassword = String(formData.get("currentPassword") || "");
      const newPassword = String(formData.get("newPassword") || "");
      const confirmPassword = String(formData.get("confirmPassword") || "");

      if (!currentPassword || !newPassword || !confirmPassword) {
        setPasswordMessage("請完整填寫所有欄位。", "error");
        return;
      }

      if (newPassword.length < 8) {
        setPasswordMessage("新密碼至少需要 8 個字元。", "error");
        return;
      }

      if (newPassword === currentPassword) {
        setPasswordMessage("新密碼不可與目前密碼相同。", "error");
        return;
      }

      if (newPassword !== confirmPassword) {
        setPasswordMessage("確認新密碼與新密碼不一致。", "error");
        return;
      }

      resetPasswordForm();
      setPasswordMessage("已通過前端驗證，尚未串接後端。", "success");
    });
  }
})();
