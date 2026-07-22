(function () {
  "use strict";

  if (window.UserSettingsMenu) return;

  const ROOT_SELECTOR = "[data-user-settings]";
  const TRIGGER_SELECTOR = "[data-user-settings-trigger]";
  const LOGIN_PATH = "/pages/login/login.html";
  const initializedRoots = new WeakSet();
  let instanceCount = 0;

  function getCurrentUserApi() {
    if (!window.CurrentUser || typeof window.CurrentUser !== "object") {
      return null;
    }
    return window.CurrentUser;
  }

  function canInitializeWithCurrentUser() {
    const currentUserApi = getCurrentUserApi();
    return Boolean(
      currentUserApi &&
        typeof currentUserApi.getCurrentUser === "function" &&
        typeof currentUserApi.clearCurrentUser === "function",
    );
  }

  function createElement(markup) {
    const template = document.createElement("template");
    template.innerHTML = markup.trim();
    return template.content.firstElementChild;
  }

  function createMenu(instanceId) {
    return createElement(`
      <div
        id="${instanceId}-menu"
        class="erp-user-settings-menu"
        data-user-settings-menu
        role="menu"
        hidden
      >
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
    `);
  }

  function createModalRoot(instanceId) {
    return createElement(`
      <div class="erp-user-settings-modal-root" data-user-settings-modals>
        <div
          class="erp-user-settings-modal"
          data-user-settings-modal="profile"
          role="dialog"
          aria-modal="true"
          aria-labelledby="${instanceId}-profile-title"
          hidden
        >
          <div class="erp-user-settings-modal-panel">
            <div class="erp-user-settings-modal-header">
              <h2 class="erp-user-settings-modal-title" id="${instanceId}-profile-title">個人資料</h2>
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

        <div
          class="erp-user-settings-modal"
          data-user-settings-modal="password"
          role="dialog"
          aria-modal="true"
          aria-labelledby="${instanceId}-password-title"
          hidden
        >
          <div class="erp-user-settings-modal-panel">
            <div class="erp-user-settings-modal-header">
              <h2 class="erp-user-settings-modal-title" id="${instanceId}-password-title">修改密碼</h2>
              <button type="button" class="erp-user-settings-modal-close" data-close-modal aria-label="關閉">
                <span class="material-symbols-outlined" data-icon="close">close</span>
              </button>
            </div>
            <form data-password-form novalidate>
              <div class="erp-user-settings-form-grid">
                <label class="erp-user-settings-form-label" for="${instanceId}-current-password">
                  目前密碼
<<<<<<< HEAD
                  <input id="${instanceId}-current-password" name="currentPassword" type="password" autocomplete="current-password" />
                </label>
                <label class="erp-user-settings-form-label" for="${instanceId}-new-password">
                  新密碼
                  <input id="${instanceId}-new-password" name="newPassword" type="password" autocomplete="new-password" />
                </label>
                <label class="erp-user-settings-form-label" for="${instanceId}-confirm-password">
                  確認新密碼
                  <input id="${instanceId}-confirm-password" name="confirmPassword" type="password" autocomplete="new-password" />
=======
                  <span class="erp-user-settings-password-field">
                    <input id="${instanceId}-current-password" name="currentPassword" type="password" autocomplete="current-password" />
                    <button type="button" data-password-toggle aria-label="顯示目前密碼" aria-pressed="false"><span class="material-symbols-outlined">visibility</span></button>
                  </span>
                </label>
                <label class="erp-user-settings-form-label" for="${instanceId}-new-password">
                  新密碼
                  <span class="erp-user-settings-password-field">
                    <input id="${instanceId}-new-password" name="newPassword" type="password" autocomplete="new-password" />
                    <button type="button" data-password-toggle aria-label="顯示新密碼" aria-pressed="false"><span class="material-symbols-outlined">visibility</span></button>
                  </span>
                </label>
                <label class="erp-user-settings-form-label" for="${instanceId}-confirm-password">
                  確認新密碼
                  <span class="erp-user-settings-password-field">
                    <input id="${instanceId}-confirm-password" name="confirmPassword" type="password" autocomplete="new-password" />
                    <button type="button" data-password-toggle aria-label="顯示確認新密碼" aria-pressed="false"><span class="material-symbols-outlined">visibility</span></button>
                  </span>
>>>>>>> master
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
    `);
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

  function getCurrentUserData() {
    const currentUserApi = getCurrentUserApi();
    if (!currentUserApi || typeof currentUserApi.getCurrentUser !== "function") {
      return null;
    }
    const rawUser =
      typeof currentUserApi.getCurrentUser === "function"
        ? currentUserApi.getCurrentUser()
        : null;
    const normalizedUser =
      rawUser &&
      typeof currentUserApi.normalizeUser === "function"
        ? currentUserApi.normalizeUser(rawUser)
        : rawUser;

    return { ...(rawUser || {}), ...(normalizedUser || {}) };
  }

  function initRoot(root) {
    if (!(root instanceof Element)) return false;
    if (!canInitializeWithCurrentUser()) return false;
    if (initializedRoots.has(root) || root.dataset.userSettingsInitialized === "true") {
      return true;
    }

    const triggers = Array.from(root.querySelectorAll(TRIGGER_SELECTOR));
    if (triggers.length === 0) return false;

    instanceCount += 1;
    const instanceId = `erp-user-settings-${instanceCount}`;
    const menu = root.querySelector("[data-user-settings-menu]") || createMenu(instanceId);
    const modalRoot =
      root.querySelector("[data-user-settings-modals]") || createModalRoot(instanceId);

    if (!menu || !modalRoot) return false;

    if (!menu.isConnected) {
      root.appendChild(menu);
    }
    if (!modalRoot.isConnected) {
      document.body.appendChild(modalRoot);
    }

    const profileModal = modalRoot.querySelector(
      '[data-user-settings-modal="profile"]',
    );
    const passwordModal = modalRoot.querySelector(
      '[data-user-settings-modal="password"]',
    );
    if (!profileModal || !passwordModal) {
      menu.remove();
      modalRoot.remove();
      return false;
    }

    const passwordForm = modalRoot.querySelector("[data-password-form]");
    const passwordMessage = modalRoot.querySelector("[data-password-message]");
    const modals = [profileModal, passwordModal];
    let lastTrigger = triggers[0];

    function setMenuState(open) {
      menu.hidden = !open;
      triggers.forEach((trigger) => {
        trigger.setAttribute("aria-expanded", open ? "true" : "false");
      });
    }

    function closeMenu() {
      setMenuState(false);
    }

    function closeModal(modal, restoreFocus = true) {
      modal.hidden = true;
      if (!document.querySelector(".erp-user-settings-modal:not([hidden])")) {
        document.body.classList.remove("erp-modal-open");
      }
      if (restoreFocus && lastTrigger && lastTrigger.isConnected) {
        lastTrigger.focus();
      }
    }

    function closeAllModals(restoreFocus = true) {
      modals.forEach((modal) => {
        modal.hidden = true;
      });
      if (!document.querySelector(".erp-user-settings-modal:not([hidden])")) {
        document.body.classList.remove("erp-modal-open");
      }
      if (restoreFocus && lastTrigger && lastTrigger.isConnected) {
        lastTrigger.focus();
      }
    }

    function setPasswordMessage(message, type) {
      if (!passwordMessage) return;
      passwordMessage.textContent = message;
      passwordMessage.classList.remove("is-error", "is-success");
      if (type) {
        passwordMessage.classList.add(`is-${type}`);
      }
    }

    function resetPasswordForm() {
      if (passwordForm) {
        passwordForm.reset();
<<<<<<< HEAD
=======
        passwordForm.querySelectorAll(".erp-user-settings-password-field").forEach((field) => {
          const input = field.querySelector("input");
          const button = field.querySelector("[data-password-toggle]");
          const icon = button?.querySelector(".material-symbols-outlined");
          if (input) input.type = "password";
          if (icon) icon.textContent = "visibility";
          if (button) {
            button.setAttribute("aria-pressed", "false");
            button.setAttribute("aria-label", "顯示密碼");
          }
        });
>>>>>>> master
      }
      setPasswordMessage("", "");
    }

    function updateProfileModal() {
      const user = getCurrentUserData();
      const fields = {
        name: ["displayName", "name", "fullName"],
        account: ["account", "username", "userName", "loginAccount", "id"],
        role: ["roleName", "role", "roleTitle"],
        email: ["email", "mail"],
        employeeCode: ["employeeCode", "employeeNo", "employeeId", "id"],
      };

      Object.entries(fields).forEach(([field, keys]) => {
        const element = profileModal.querySelector(`[data-profile-field="${field}"]`);
        if (element) {
          element.textContent = pickUserField(user, keys);
        }
      });
    }

    function openModal(modal) {
      closeMenu();
      closeAllModals(false);
      modal.hidden = false;
      document.body.classList.add("erp-modal-open");

      if (modal === profileModal) {
        updateProfileModal();
      } else {
        resetPasswordForm();
      }

      const firstFocusable = modal.querySelector(
        "input, button, [href], [tabindex]:not([tabindex='-1'])",
      );
      if (firstFocusable) {
        firstFocusable.focus();
      }
    }

    triggers.forEach((trigger) => {
      trigger.setAttribute("aria-haspopup", "menu");
      trigger.setAttribute("aria-controls", menu.id);
      trigger.setAttribute("aria-expanded", "false");
      trigger.addEventListener("click", (event) => {
        event.stopPropagation();
        lastTrigger = trigger;
        setMenuState(menu.hidden);
      });
    });

    menu.addEventListener("click", (event) => {
      const target =
        event.target instanceof Element
          ? event.target.closest("[data-user-settings-action]")
          : null;
      if (!target) return;

      const action = target.getAttribute("data-user-settings-action");
      if (action === "profile") {
        openModal(profileModal);
      } else if (action === "password") {
        openModal(passwordModal);
      } else if (action === "logout") {
        closeMenu();
        const currentUserApi = getCurrentUserApi();
        if (!currentUserApi || typeof currentUserApi.clearCurrentUser !== "function") {
          return;
        }
        currentUserApi.clearCurrentUser();
        window.location.replace(LOGIN_PATH);
      }
    });

    document.addEventListener("click", (event) => {
      if (!(event.target instanceof Node) || !root.contains(event.target)) {
        closeMenu();
      }
    });

    document.addEventListener("keydown", (event) => {
      if (event.key !== "Escape") return;
      const openedModal = modals.find((modal) => !modal.hidden);
      if (openedModal) {
        closeModal(openedModal);
      } else {
        closeMenu();
      }
    });

    modals.forEach((modal) => {
      modal.addEventListener("click", (event) => {
        if (event.target === modal) {
          closeModal(modal);
        }
      });
    });

    modalRoot.querySelectorAll("[data-close-modal]").forEach((button) => {
      button.addEventListener("click", () => closeAllModals());
    });

<<<<<<< HEAD
=======
    modalRoot.querySelectorAll("[data-password-toggle]").forEach((button) => {
      button.addEventListener("click", () => {
        const field = button.closest(".erp-user-settings-password-field");
        const input = field?.querySelector("input");
        const icon = button.querySelector(".material-symbols-outlined");
        if (!input || !icon) return;

        const showPassword = input.type === "password";
        input.type = showPassword ? "text" : "password";
        icon.textContent = showPassword ? "visibility_off" : "visibility";
        button.setAttribute("aria-pressed", String(showPassword));
        button.setAttribute("aria-label", showPassword ? "隱藏密碼" : "顯示密碼");
      });
    });

>>>>>>> master
    if (passwordForm) {
      passwordForm.addEventListener("submit", async (event) => {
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

        const submitButton = passwordForm.querySelector('button[type="submit"]');
        submitButton.disabled = true;
        try {
          const response = await fetch("/api/auth/change-password", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ currentPassword, newPassword }),
          });
          const payload = await response.json().catch(() => null);
          if (!response.ok || !payload?.success) {
            throw new Error(payload?.message || "密碼修改失敗。");
          }

          passwordForm.reset();
          setPasswordMessage("密碼修改成功，請使用新密碼重新登入。", "success");
          const currentUserApi = getCurrentUserApi();
          currentUserApi?.forgetRememberedUser?.();
          window.setTimeout(() => {
            currentUserApi?.clearCurrentUser?.();
            window.location.replace(LOGIN_PATH);
          }, 1000);
        } catch (error) {
          setPasswordMessage(error.message || "密碼修改失敗。", "error");
        } finally {
          submitButton.disabled = false;
        }
      });
    }

    closeMenu();
    root.dataset.userSettingsInitialized = "true";
    initializedRoots.add(root);
    return true;
  }

  function init(scope = document) {
    const roots = [];
    if (scope instanceof Element && scope.matches(ROOT_SELECTOR)) {
      roots.push(scope);
    }
    if (scope && typeof scope.querySelectorAll === "function") {
      roots.push(...scope.querySelectorAll(ROOT_SELECTOR));
    }
    return roots.reduce(
      (initializedCount, root) => initializedCount + (initRoot(root) ? 1 : 0),
      0,
    );
  }

  window.UserSettingsMenu = Object.freeze({ init });

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", () => init(document), {
      once: true,
    });
  } else {
    init(document);
  }
})();
