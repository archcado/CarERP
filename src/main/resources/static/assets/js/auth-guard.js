function getCurrentUserFromStorage() {
  if (window.CurrentUser) return window.CurrentUser.getCurrentUser();
  const rawUser =
    sessionStorage.getItem("carErpCurrentUser") ||
    localStorage.getItem("carErpCurrentUser");

  if (!rawUser) return null;

  try {
    return JSON.parse(rawUser);
  } catch (error) {
    console.warn("目前登入者資料格式錯誤", error);
    sessionStorage.removeItem("carErpCurrentUser");
    localStorage.removeItem("carErpCurrentUser");
    return null;
  }
}

function requireRoles(allowedRoles) {
  const currentUser = getCurrentUserFromStorage();

  if (!currentUser || !currentUser.token) {
    window.location.href = "/pages/login/login.html";
    return;
  }

  const normalizedRoles = allowedRoles.map((role) => String(role).toUpperCase());
  if (!normalizedRoles.includes(String(currentUser.role).toUpperCase())) {
    alert("你沒有權限進入此頁面");
    window.location.href = "/pages/dashboard/dashboard.html";
  }
}
