(function () {
  function request(actionLabel) {
    return new Promise((resolve) => {
      const overlay = document.createElement("div");
      overlay.className =
        "fixed inset-0 z-[100] flex items-center justify-center bg-black/50 p-4";
      overlay.innerHTML = `
        <div class="w-full max-w-md rounded-xl border border-surface-border bg-surface-elevated p-6 shadow-2xl" role="dialog" aria-modal="true" aria-labelledby="employeeIdDialogTitle">
          <h2 id="employeeIdDialogTitle" class="font-headline-md text-headline-md text-on-surface">驗證員工編號</h2>
          <p class="mt-2 text-sm text-on-surface-variant">請輸入目前登入者的員工編號以${actionLabel}。</p>
          <input type="text" class="erp-filter-control mt-5 w-full" autocomplete="off" aria-label="員工編號" placeholder="請輸入員工編號" />
          <p class="mt-2 hidden text-sm text-error" data-employee-id-error>請輸入員工編號。</p>
          <div class="mt-6 flex justify-end gap-3">
            <button type="button" class="erp-btn-secondary is-lg" data-employee-id-cancel>取消</button>
            <button type="button" class="erp-btn-primary is-lg" data-employee-id-confirm>確認</button>
          </div>
        </div>
      `;

      const input = overlay.querySelector("input");
      const error = overlay.querySelector("[data-employee-id-error]");
      let settled = false;

      function finish(value) {
        if (settled) return;
        settled = true;
        document.removeEventListener("keydown", handleKeydown);
        overlay.remove();
        resolve(value);
      }

      function confirm() {
        const employeeId = input.value.trim();
        if (!employeeId) {
          error.classList.remove("hidden");
          input.focus();
          return;
        }
        finish(employeeId);
      }

      function handleKeydown(event) {
        if (event.key === "Escape") finish(null);
        if (event.key === "Enter") confirm();
      }

      overlay.querySelector("[data-employee-id-cancel]").addEventListener("click", () => finish(null));
      overlay.querySelector("[data-employee-id-confirm]").addEventListener("click", confirm);
      overlay.addEventListener("click", (event) => {
        if (event.target === overlay) finish(null);
      });
      document.addEventListener("keydown", handleKeydown);
      document.body.appendChild(overlay);
      input.focus();
    });
  }

  window.EmployeeIdDialog = Object.freeze({ request });
})();
