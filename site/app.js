(() => {
  "use strict";

  // 1. Mobile Navigation Toggle
  const menuToggle = document.querySelector(".menu-toggle");
  const primaryNav = document.getElementById("primary-nav");

  if (menuToggle && primaryNav) {
    const closeMenu = () => {
      menuToggle.setAttribute("aria-expanded", "false");
      primaryNav.classList.remove("is-open");
    };

    menuToggle.addEventListener("click", () => {
      const expanded = menuToggle.getAttribute("aria-expanded") === "true";
      menuToggle.setAttribute("aria-expanded", String(!expanded));
      primaryNav.classList.toggle("is-open", !expanded);
    });

    primaryNav.querySelectorAll("a").forEach((link) => {
      link.addEventListener("click", closeMenu);
    });

    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape" && primaryNav.classList.contains("is-open")) {
        closeMenu();
        menuToggle.focus();
      }
    });
  }

  // 2. Interactive Mini Match-3 Board (6x6)
  const GEMS = [
    { id: 0, name: "Красный камешек", src: "assets/gems/gem_0_red_circle.webp" },
    { id: 1, name: "Синяя капля", src: "assets/gems/gem_1_blue_drop.webp" },
    { id: 2, name: "Жёлтый шестигранник", src: "assets/gems/gem_2_yellow_hex.webp" },
    { id: 3, name: "Зелёный треугольник", src: "assets/gems/gem_3_green_tri.webp" },
    { id: 4, name: "Фиолетовый кристалл", src: "assets/gems/gem_4_purple_diamond.webp" },
    { id: 5, name: "Оранжевый квадрат", src: "assets/gems/gem_5_orange_square.webp" },
  ];

  const SIZE = 6;
  const boardEl = document.getElementById("match-board");
  const scoreEl = document.getElementById("demo-score");
  const movesEl = document.getElementById("demo-moves");
  const statusEl = document.getElementById("demo-status");
  const btnHint = document.getElementById("btn-hint");
  const btnShuffle = document.getElementById("btn-shuffle");

  let grid = [];
  let selected = null;
  let hintPair = null;
  let busy = false;
  let score = 0;
  let moves = 0;

  const idx = (r, c) => r * SIZE + c;
  const randomGem = () => Math.floor(Math.random() * GEMS.length);

  function findMatches(state) {
    const matched = new Set();

    // Horizontal
    for (let r = 0; r < SIZE; r++) {
      let run = 1;
      for (let c = 1; c < SIZE; c++) {
        if (state[idx(r, c)] === state[idx(r, c - 1)]) {
          run++;
        } else {
          if (run >= 3) {
            for (let k = c - run; k < c; k++) matched.add(idx(r, k));
          }
          run = 1;
        }
      }
      if (run >= 3) {
        for (let k = SIZE - run; k < SIZE; k++) matched.add(idx(r, k));
      }
    }

    // Vertical
    for (let c = 0; c < SIZE; c++) {
      let run = 1;
      for (let r = 1; r < SIZE; r++) {
        if (state[idx(r, c)] === state[idx(r - 1, c)]) {
          run++;
        } else {
          if (run >= 3) {
            for (let k = r - run; k < r; k++) matched.add(idx(k, c));
          }
          run = 1;
        }
      }
      if (run >= 3) {
        for (let k = SIZE - run; k < SIZE; k++) matched.add(idx(k, c));
      }
    }

    return matched;
  }

  function findValidMove(state) {
    for (let r = 0; r < SIZE; r++) {
      for (let c = 0; c < SIZE; c++) {
        const a = idx(r, c);
        const neighbors = [];
        if (c + 1 < SIZE) neighbors.push(idx(r, c + 1));
        if (r + 1 < SIZE) neighbors.push(idx(r + 1, c));

        for (const b of neighbors) {
          if (state[a] === state[b]) continue;
          const copy = state.slice();
          [copy[a], copy[b]] = [copy[b], copy[a]];
          if (findMatches(copy).size > 0) {
            return [a, b];
          }
        }
      }
    }
    return null;
  }

  function generatePlayableGrid() {
    let attempts = 0;
    while (attempts < 80) {
      attempts++;
      const next = new Array(SIZE * SIZE);
      for (let r = 0; r < SIZE; r++) {
        for (let c = 0; c < SIZE; c++) {
          let g = randomGem();
          while (
            (c >= 2 && next[idx(r, c - 1)] === g && next[idx(r, c - 2)] === g) ||
            (r >= 2 && next[idx(r - 1, c)] === g && next[idx(r - 2, c)] === g)
          ) {
            g = (g + 1) % GEMS.length;
          }
          next[idx(r, c)] = g;
        }
      }
      if (findValidMove(next)) return next;
    }
    return new Array(SIZE * SIZE).fill(0).map((_, i) => i % GEMS.length);
  }

  function renderBoard(poppingSet = new Set()) {
    if (!boardEl) return;
    boardEl.innerHTML = "";
    for (let r = 0; r < SIZE; r++) {
      for (let c = 0; c < SIZE; c++) {
        const i = idx(r, c);
        const gem = GEMS[grid[i]];
        const cell = document.createElement("button");
        cell.type = "button";
        cell.className = "gem-cell";
        if ((r + c) % 2 === 1) cell.classList.add("is-alt");
        if (selected === i) cell.classList.add("is-selected");
        if (hintPair && (hintPair[0] === i || hintPair[1] === i)) {
          cell.classList.add("is-hint");
        }
        if (poppingSet.has(i)) cell.classList.add("is-pop");

        cell.setAttribute("aria-label", `${gem.name}, строка ${r + 1}, столбец ${c + 1}`);
        cell.setAttribute("aria-pressed", String(selected === i));
        cell.dataset.index = String(i);

        const img = document.createElement("img");
        img.src = gem.src;
        img.alt = "";
        img.width = 56;
        img.height = 56;
        cell.appendChild(img);

        cell.addEventListener("click", () => handleCellClick(i));
        boardEl.appendChild(cell);
      }
    }
  }

  function isAdjacent(a, b) {
    const r1 = Math.floor(a / SIZE);
    const c1 = a % SIZE;
    const r2 = Math.floor(b / SIZE);
    const c2 = b % SIZE;
    return Math.abs(r1 - r2) + Math.abs(c1 - c2) === 1;
  }

  function collapseAndRefill(matched) {
    for (let c = 0; c < SIZE; c++) {
      const remaining = [];
      for (let r = SIZE - 1; r >= 0; r--) {
        const i = idx(r, c);
        if (!matched.has(i)) remaining.push(grid[i]);
      }
      while (remaining.length < SIZE) {
        remaining.push(randomGem());
      }
      for (let r = SIZE - 1; r >= 0; r--) {
        grid[idx(r, c)] = remaining[SIZE - 1 - r];
      }
    }
  }

  function resolveCascades(totalMatched = 0) {
    const matches = findMatches(grid);
    if (matches.size === 0) {
      if (!findValidMove(grid)) {
        grid = generatePlayableGrid();
        statusEl.textContent = "Ходов не осталось, поле автоматически перемешано.";
      } else if (totalMatched > 0) {
        statusEl.textContent = `Отличная комбинация! Собрано фишек за ход: ${totalMatched}.`;
      }
      busy = false;
      renderBoard();
      return;
    }

    score += matches.size;
    scoreEl.textContent = String(score);
    renderBoard(matches);

    window.setTimeout(() => {
      collapseAndRefill(matches);
      renderBoard();
      window.setTimeout(() => resolveCascades(totalMatched + matches.size), 140);
    }, 180);
  }

  function handleCellClick(i) {
    if (busy) return;
    hintPair = null;

    if (selected === null) {
      selected = i;
      renderBoard();
      return;
    }

    if (selected === i) {
      selected = null;
      renderBoard();
      return;
    }

    if (!isAdjacent(selected, i)) {
      selected = i;
      renderBoard();
      return;
    }

    const a = selected;
    const b = i;
    selected = null;

    [grid[a], grid[b]] = [grid[b], grid[a]];
    const matches = findMatches(grid);

    if (matches.size === 0) {
      [grid[a], grid[b]] = [grid[b], grid[a]];
      statusEl.textContent = "Эта пара не собирает три в ряд. Попробуйте соседние фишки.";
      renderBoard();
      return;
    }

    busy = true;
    moves += 1;
    movesEl.textContent = String(moves);
    resolveCascades(0);
  }

  if (boardEl) {
    grid = generatePlayableGrid();
    renderBoard();

    btnHint?.addEventListener("click", () => {
      if (busy) return;
      hintPair = findValidMove(grid);
      if (hintPair) {
        statusEl.textContent = "Подсвечена пара клеток, которые соберут комбинацию.";
      } else {
        grid = generatePlayableGrid();
        hintPair = findValidMove(grid);
        statusEl.textContent = "Поле обновлено и найдена новая комбинация.";
      }
      renderBoard();
    });

    btnShuffle?.addEventListener("click", () => {
      if (busy) return;
      selected = null;
      hintPair = null;
      grid = generatePlayableGrid();
      statusEl.textContent = "Поле перемешано. Можно продолжать игру.";
      renderBoard();
    });
  }

  // 3. Biomes Interactive Switcher
  const BIOMES = {
    meadows: {
      img: "assets/bg/card_biome_1_meadows.webp",
      alt: "Иллюстрация биома Зелёные Поляны",
      status: "Доступно в актуальной сборке",
      name: "Зелёные Поляны (Луга)",
      desc: "Солнечные парящие острова с сочной травой, полевыми цветами и деревянными мостиками. Стартовый мир знакомит с основами игры и первыми преградами.",
      obstacles: "Газон, деревянные ящики (1 и 2 касания), садовая лоза поверх фишек, разрастающийся сорняк",
      drawer: "Резной дубовый ящик с цветочной резьбой",
      animals: "Альпака, павлин (распускает хвост по нажатию)",
      buildings: "Старая обсерватория, беседка с качелями",
    },
    jungle: {
      img: "assets/bg/card_biome_2_jungle.webp",
      alt: "Иллюстрация биома Изумрудные Дебри",
      status: "Планируется в первой публичной версии (MVP)",
      name: "Изумрудные Дебри (Джунгли)",
      desc: "Тропические заросли, древние каменные руины, лианы и водопады. Открывается по звёздной дорожке Лугов с комфортным стартом.",
      obstacles: "Тропический мох, корзины с фруктами, паутина, каменные тотемы, разрастающиеся лианы",
      drawer: "Бамбуковый выдвижной ящик",
      animals: "Красная панда, хамелеон (меняет цвет по нажатию)",
      buildings: "Древний храм с золотым идолом, домик на гигантском дереве",
    },
    winter: {
      img: "assets/bg/card_biome_3_winter.webp",
      alt: "Иллюстрация биома Морозные Вершины",
      status: "Планируется в первой публичной версии (MVP)",
      name: "Морозные Вершины (Зима)",
      desc: "Заснеженные горные пики, ледники, сосульки и северное сияние. Новые зимние преграды требуют продуманных каскадов и бонусов.",
      obstacles: "Иней, ледяные кубики, плотные сугробы, ледяные корки поверх фишек, метель",
      drawer: "Ледяной резной ящик",
      animals: "Белый медвежонок, полярная сова",
      buildings: "Ледяной замок, фонтан с северным сиянием",
    },
    desert: {
      img: "assets/bg/card_biome_4_desert.webp",
      alt: "Иллюстрация биома Песчаные Дюны",
      status: "Планируется в первой публичной версии (MVP)",
      name: "Песчаные Дюны (Пустыня)",
      desc: "Тёплые барханы, зелёные оазисы, древние пирамиды и песчаные вихри. Четвёртый мир с самыми изобретательными раскладками.",
      obstacles: "Тонкий песок, глиняные горшки, каменные плиты, древние руины, зыбучий песок",
      drawer: "Глиняный ящик с золотой ручкой",
      animals: "Каракал (степная рысь), золотой скарабей",
      buildings: "Маленькая пирамида, шатёр звездочёта",
    },
  };

  const biomeTabs = document.querySelectorAll(".biome-tab");
  const biomePanel = document.getElementById("panel-biome");
  const biomeImg = document.getElementById("biome-img");
  const biomeStatus = document.getElementById("biome-status");
  const biomeName = document.getElementById("biome-name");
  const biomeDesc = document.getElementById("biome-desc");
  const biomeObstacles = document.getElementById("biome-obstacles");
  const biomeDrawer = document.getElementById("biome-drawer");
  const biomeAnimals = document.getElementById("biome-animals");
  const biomeBuildings = document.getElementById("biome-buildings");

  function selectBiome(key, activeTab) {
    const data = BIOMES[key];
    if (!data) return;

    biomeTabs.forEach((tab) => {
      const isSelected = tab === activeTab;
      tab.classList.toggle("is-active", isSelected);
      tab.setAttribute("aria-selected", String(isSelected));
    });

    if (biomePanel && activeTab) {
      biomePanel.setAttribute("aria-labelledby", activeTab.id);
    }

    biomeImg.src = data.img;
    biomeImg.alt = data.alt;
    biomeStatus.textContent = data.status;
    biomeName.textContent = data.name;
    biomeDesc.textContent = data.desc;
    biomeObstacles.textContent = data.obstacles;
    biomeDrawer.textContent = data.drawer;
    biomeAnimals.textContent = data.animals;
    biomeBuildings.textContent = data.buildings;
  }

  biomeTabs.forEach((tab) => {
    tab.addEventListener("click", () => selectBiome(tab.dataset.biome, tab));
  });

  // 4. Booster Combo Lab
  const COMBOS = {
    "rocket+rocket": {
      title: "Ракета + Ракета",
      desc: "Очищает один полный ряд и один полный столбец крестом от точки слияния.",
    },
    "bomb+rocket": {
      title: "Ракета + Бомба",
      desc: "Очищает сразу три ряда и три столбца крестом от точки слияния.",
    },
    "bomb+bomb": {
      title: "Бомба + Бомба",
      desc: "Создаёт усиленный взрыв по площади 5 × 5 клеток.",
    },
    "multi+rocket": {
      title: "Мультишар + Ракета",
      desc: "Превращает все фишки самого распространённого цвета в Ракеты и запускает их по очереди.",
    },
    "bomb+multi": {
      title: "Мультишар + Бомба",
      desc: "Превращает все фишки самого распространённого цвета в Бомбы и детонирует их.",
    },
    "multi+multi": {
      title: "Мультишар + Мультишар",
      desc: "Очищает всё игровое поле и снимает один слой прочности со всех препятствий.",
    },
  };

  const comboState = { first: "rocket", second: "bomb" };
  const comboTitle = document.getElementById("combo-title");
  const comboDesc = document.getElementById("combo-desc");

  function updateCombo() {
    const key = [comboState.first, comboState.second].sort().join("+");
    const info = COMBOS[key];
    if (info && comboTitle && comboDesc) {
      comboTitle.textContent = info.title;
      comboDesc.textContent = info.desc;
    }
  }

  document.querySelectorAll(".combo-buttons").forEach((group) => {
    const slot = group.dataset.slot;
    group.querySelectorAll(".combo-btn").forEach((btn) => {
      btn.addEventListener("click", () => {
        group.querySelectorAll(".combo-btn").forEach((b) => b.classList.remove("is-selected"));
        btn.classList.add("is-selected");
        comboState[slot] = btn.dataset.val;
        updateCombo();
      });
    });
  });

  // 5. Interactive Shuflyatki Drawers Accordion
  document.querySelectorAll(".drawer-trigger").forEach((trigger) => {
    trigger.addEventListener("click", () => {
      const targetId = trigger.getAttribute("aria-controls");
      const content = document.getElementById(targetId);
      const drawer = trigger.closest(".cabinet-drawer");
      const isExpanded = trigger.getAttribute("aria-expanded") === "true";

      trigger.setAttribute("aria-expanded", String(!isExpanded));
      if (content) content.hidden = isExpanded;
      if (drawer) drawer.classList.toggle("is-open", !isExpanded);
    });
  });

  // 6. Auto-fetch Latest GitHub Release APK
  const REPO_LATEST_API =
    "https://api.github.com/repos/Vovan251297/shuflyadki-match3-godot/releases/latest";

  function formatMb(bytes) {
    if (!Number.isFinite(bytes) || bytes <= 0) return "";
    return `${(bytes / (1024 * 1024)).toFixed(1).replace(".", ",")} МБ`;
  }

  async function syncLatestRelease() {
    try {
      const response = await fetch(REPO_LATEST_API, {
        headers: { Accept: "application/vnd.github+json" },
      });
      if (!response.ok) return;

      const release = await response.json();
      const tag = typeof release.tag_name === "string" ? release.tag_name.trim() : "";
      const assets = Array.isArray(release.assets) ? release.assets : [];
      const apk = assets.find(
        (item) => typeof item.name === "string" && item.name.toLowerCase().endsWith(".apk")
      );

      const downloadUrl = apk?.browser_download_url || release.html_url;
      const sizeLabel = apk ? formatMb(apk.size) : "";

      if (tag) {
        const navLink = document.querySelector("[data-release-nav]");
        if (navLink) navLink.textContent = `Скачать ${tag}`;

        const factEl = document.querySelector("[data-release-fact]");
        if (factEl) factEl.textContent = `Актуальная сборка ${tag} (Луга, музыка и SFX)`;

        const roadmapEl = document.querySelector("[data-release-roadmap]");
        if (roadmapEl) roadmapEl.textContent = `Сборка ${tag} (актуальная):`;

        const headingEl = document.querySelector("[data-release-heading]");
        if (headingEl) headingEl.textContent = `Шуфлятки ${tag}`;

        BIOMES.meadows.status = `Доступно в сборке ${tag}`;
        const meadowsTab = document.getElementById("tab-meadows");
        if (meadowsTab?.classList.contains("is-active") && biomeStatus) {
          biomeStatus.textContent = BIOMES.meadows.status;
        }
      }

      if (sizeLabel) {
        const metaEl = document.querySelector("[data-release-meta]");
        if (metaEl) {
          metaEl.textContent = `APK для Android · ${sizeLabel} · Godot 4`;
        }
      }

      if (downloadUrl) {
        const heroBtn = document.querySelector('[data-release-link="hero"]');
        if (heroBtn) {
          heroBtn.href = downloadUrl;
          heroBtn.textContent = tag ? `Скачать APK ${tag}` : "Скачать последнюю APK";
        }

        const cardBtn = document.querySelector('[data-release-link="card"]');
        if (cardBtn) {
          cardBtn.href = downloadUrl;
          if (apk?.name && sizeLabel) {
            cardBtn.textContent = `Скачать ${apk.name} (${sizeLabel})`;
          } else if (apk?.name) {
            cardBtn.textContent = `Скачать ${apk.name}`;
          }
        }
      }
    } catch {
      // Fallback links to /releases/latest stay active if GitHub API is unreachable.
    }
  }

  syncLatestRelease();
})();
