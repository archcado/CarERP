(() => {
  const modal = document.getElementById("salespersonModal");
  const form = document.getElementById("salespersonForm");
  const modalTitle = document.getElementById("salespersonModalTitle");
  const submitButton = document.getElementById("salespersonSubmitButton");
  const openCreateSalespersonButton = document.getElementById(
    "openCreateSalespersonButton",
  );
  const closeButtons = modal.querySelectorAll("[data-close-salesperson-modal]");
  const businessIdInput = document.getElementById("businessId");
  const businessNameInput = document.getElementById("businessName");
  const birthdayInput = document.getElementById("birthday");
  const idNumberInput = document.getElementById("idNumber");
  const mobilePhoneInput = document.getElementById("mobilePhone");
  const emailInput = document.getElementById("email");
  const remarksInput = document.getElementById("remarks");

  const salespersons = {
    S001: {
      businessId: "S001",
      name: "王大明",
      birthday: "1990-05-12",
      idNumber: "A123456789",
      mobilePhone: "0912-345-678",
      email: "wang@example.com",
      remarks: "",
    },
    S002: {
      businessId: "S002",
      name: "陳怡君",
      birthday: "1992-08-20",
      idNumber: "B223456789",
      mobilePhone: "0922-456-789",
      email: "chen@example.com",
      remarks: "",
    },
    S003: {
      businessId: "S003",
      name: "林雅婷",
      birthday: "1991-11-03",
      idNumber: "C123456789",
      mobilePhone: "0933-456-789",
      email: "lin@example.com",
      remarks: "",
    },
    S004: {
      businessId: "S004",
      name: "張志豪",
      birthday: "1989-03-15",
      idNumber: "D123456789",
      mobilePhone: "0944-456-789",
      email: "chang@example.com",
      remarks: "",
    },
  };

  let salespersonFormMode = "create";
  let editingSalespersonId = null;
  let lastTriggerButton = null;

  function showSalespersonModal() {
    modal.classList.remove("hidden");
    modal.classList.add("flex");
    modal.setAttribute("aria-hidden", "false");
    document.body.style.overflow = "hidden";
    requestAnimationFrame(() => businessIdInput.focus());
  }

  function setCreateModeDefaults() {
    salespersonFormMode = "create";
    editingSalespersonId = null;
    form.reset();
    modalTitle.textContent = "新增業務人員";
    submitButton.textContent = "新增";
    businessIdInput.readOnly = false;
  }

  function openCreateSalespersonModal(triggerButton = null) {
    lastTriggerButton = triggerButton || openCreateSalespersonButton;
    setCreateModeDefaults();
    showSalespersonModal();
  }

  function openEditSalespersonModal(salespersonId, triggerButton = null) {
    const salesperson = salespersons[salespersonId];

    if (!salesperson) {
      console.error("找不到業務資料：", salespersonId);
      return;
    }

    lastTriggerButton = triggerButton;
    salespersonFormMode = "edit";
    editingSalespersonId = salespersonId;

    modalTitle.textContent = "編輯業務人員";
    submitButton.textContent = "儲存修改";

    businessIdInput.value = salesperson.businessId;
    businessIdInput.readOnly = true;
    businessNameInput.value = salesperson.name || "";
    birthdayInput.value = salesperson.birthday || "";
    idNumberInput.value = salesperson.idNumber || "";
    mobilePhoneInput.value = salesperson.mobilePhone || "";
    emailInput.value = salesperson.email || "";
    remarksInput.value = salesperson.remarks || "";

    showSalespersonModal();
  }

  function closeSalespersonModal() {
    modal.classList.add("hidden");
    modal.classList.remove("flex");
    modal.setAttribute("aria-hidden", "true");
    document.body.style.overflow = "";
    setCreateModeDefaults();

    if (lastTriggerButton) {
      lastTriggerButton.focus();
    }
  }

  function bindEditButtons() {
    document.querySelectorAll("[data-edit-salesperson]").forEach((button) => {
      button.addEventListener("click", () => {
        const salespersonId = button.dataset.salespersonId || "";
        openEditSalespersonModal(salespersonId, button);
      });
    });
  }

  function bindEvents() {
    openCreateSalespersonButton.addEventListener("click", () => {
      openCreateSalespersonModal(openCreateSalespersonButton);
    });

    closeButtons.forEach((button) => {
      button.addEventListener("click", closeSalespersonModal);
    });

    modal.addEventListener("click", (event) => {
      if (event.target === modal) {
        closeSalespersonModal();
      }
    });

    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape" && !modal.classList.contains("hidden")) {
        closeSalespersonModal();
      }
    });

    form.addEventListener("submit", (event) => {
      event.preventDefault();

      if (!form.reportValidity()) {
        return;
      }

      const formData = Object.fromEntries(new FormData(form).entries());

      if (salespersonFormMode === "create") {
        console.log("新增業務人員：", formData);
      } else {
        console.log("編輯業務人員：", editingSalespersonId, formData);
      }

      closeSalespersonModal();
    });
  }

  function applyQueryMode() {
    const params = new URLSearchParams(window.location.search);
    const mode = params.get("mode");
    const salespersonId = params.get("id");

    if (mode === "edit" && salespersonId) {
      const editButton = document.querySelector(
        `[data-edit-salesperson][data-salesperson-id="${salespersonId}"]`,
      );
      openEditSalespersonModal(salespersonId, editButton || openCreateSalespersonButton);
    }
  }

  bindEditButtons();
  bindEvents();
  applyQueryMode();
})();
