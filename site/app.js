(() => {
  "use strict";

  const API_URL =
    "https://api.github.com/repos/Vovan251297/shuflyadki-match3-godot/releases/latest";
  const FALLBACK_URL =
    "https://github.com/Vovan251297/shuflyadki-match3-godot/releases/latest";
  const RELEASE_UNAVAILABLE_TEXT = "Последняя версия доступна в GitHub Releases";

  // Screen switching
  const mainImage = document.getElementById("screen-main");
  const screenTabs = Array.from(document.querySelectorAll('[role="tab"]'));

  function selectScreen(tab) {
    screenTabs.forEach((item) => {
      const isActive = item === tab;
      item.setAttribute("aria-selected", isActive ? "true" : "false");
      item.classList.toggle("is-active", isActive);
    });
    if (mainImage && tab) {
      mainImage.src = tab.dataset.src;
      mainImage.alt = tab.dataset.alt;
    }
  }

  screenTabs.forEach((tab) => {
    tab.addEventListener("click", () => selectScreen(tab));
  });

  if (screenTabs[0]) {
    selectScreen(screenTabs[0]);
  }

  function formatMb(bytes) {
    if (typeof bytes !== "number" || !Number.isFinite(bytes) || bytes <= 0) return "";
    return `${(bytes / (1024 * 1024)).toFixed(1).replace(".", ",")} МБ`;
  }

  async function syncLatestRelease() {
    try {
      const response = await fetch(API_URL, {
        headers: { Accept: "application/vnd.github+json" },
      });
      if (!response.ok) {
        throw new Error("GitHub API returned an error status");
      }
      const release = await response.json();
      if (!release || typeof release.tag_name !== "string") {
        throw new Error("Invalid release payload");
      }
      const tag = release.tag_name.trim();
      if (!tag) {
        throw new Error("Missing release tag");
      }
      const assets = Array.isArray(release.assets) ? release.assets : [];
      const apk = assets.find(
        (item) => item && typeof item.name === "string" && item.name.toLowerCase().endsWith(".apk")
      );

      const primaryButton = document.querySelector('[data-release-link="primary"]');
      if (primaryButton) {
        if (apk && typeof apk.browser_download_url === "string") {
          primaryButton.href = apk.browser_download_url;
        } else if (typeof release.html_url === "string") {
          primaryButton.href = release.html_url;
        } else {
          primaryButton.href = FALLBACK_URL;
        }
        primaryButton.textContent = `Скачать APK ${tag}`;
      }

      const meta = document.querySelector("[data-release-meta]");
      if (meta) {
        if (apk) {
          const sizeLabel = formatMb(apk.size);
          if (sizeLabel) {
            meta.textContent = `Последний релиз: ${tag} · ${apk.name} · ${sizeLabel}`;
          } else {
            meta.textContent = `Последний релиз: ${tag} · ${apk.name}`;
          }
        } else {
          meta.textContent = `Последний релиз: ${tag}`;
        }
      }
    } catch {
      const primaryButton = document.querySelector('[data-release-link="primary"]');
      if (primaryButton) {
        primaryButton.href = FALLBACK_URL;
        primaryButton.textContent = "Скачать последнюю APK";
      }
      const meta = document.querySelector("[data-release-meta]");
      if (meta) {
        meta.textContent = RELEASE_UNAVAILABLE_TEXT;
      }
    }
  }

  syncLatestRelease();
})();
