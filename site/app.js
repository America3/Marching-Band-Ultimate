(() => {
  "use strict";

  const SAVE_KEY = "marching-band-ultimate-show-v1";
  const SNAPSHOT_KEY = `${SAVE_KEY}-snapshot`;
  const FIELD_ASSET_ROOT = "https://raw.githubusercontent.com/America3/Marching-Band-Ultimate/main/Sources/inspirational%20assets/Fields";
  const initialShow = () => ({
    version: 1,
    showTitle: "Friday Night Lights",
    school: "Your School",
    division: "FBS",
    opponent: "Rival U",
    primary: "#E5B94F",
    accent: "#F5F1E7",
    schoolAbbreviation: "BAND",
    schoolMascot: "Marchers",
    schoolConference: "",
    fieldPath: "",
    opponentAbbreviation: "RIVAL",
    opponentPrimary: "#B84B44",
    opponentFieldPath: "",
    venue: "home",
    bandSize: 56,
    tempo: 120,
    reputation: 0,
    score: [0, 0],
    quarter: 1,
    seconds: 900,
    formations: [
      { name: "Opening Block", type: "block", custom: null },
      { name: "Arrowhead", type: "arrow", custom: null },
      { name: "Diamond", type: "diamond", custom: null },
      { name: "Finale", type: "star", custom: null }
    ],
    current: 0,
    sound: false
  });

  const state = initialShow();
  const $ = (selector) => document.querySelector(selector);
  const canvas = $("#fieldCanvas");
  const ctx = canvas.getContext("2d");
  const refs = {
    school: $("#schoolInput"), division: $("#divisionInput"), opponent: $("#opponentInput"),
    primary: $("#primaryColorInput"), accent: $("#accentColorInput"), bandSize: $("#bandSizeInput"),
    tempo: $("#tempoInput"), formation: $("#formationSelect"), sound: $("#soundToggle")
  };
  let activeView = "builder";
  let animationFrame = 0;
  let transitionFrom = null;
  let transitionStarted = 0;
  let showTimer = 0;
  let gameTimer = 0;
  let toastTimer = 0;
  let audioContext = null;
  let dragging = -1;
  let dragPositions = null;
  let challengeTimer = 0;
  let challengeActive = "";
  let challengeHits = 0;
  let challengeExpected = 0;
  let schoolDirectory = [];
  let directoryRequest = 0;
  let stadiumImage = null;
  let stadiumRequest = 0;

  const cueSongs = {
    pregame: [392, 523, 659, 784, 659, 523],
    kickoff: [523, 659, 784, 659, 523, 392],
    defense: [220, 220, 330, 220, 330, 220],
    touchdown: [523, 659, 784, 1047, 784, 1047],
    halftime: [392, 494, 587, 659, 587, 494, 392],
    timeout: [392, 330, 262, 330],
    fight: [523, 587, 659, 784, 659, 587, 523, 392]
  };

  function safeText(value, fallback, max = 64) {
    if (typeof value !== "string") return fallback;
    const text = value.trim().slice(0, max);
    return text || fallback;
  }

  function validHex(value) {
    return typeof value === "string" && /^#[0-9a-f]{6}$/i.test(value);
  }

  function safeFieldPath(value) {
    if (typeof value !== "string") return "";
    const parts = value.split("/");
    if (![2, 3].includes(parts.length) || !parts.at(-1)?.toLowerCase().endsWith(".png")) return "";
    if (parts.some((part) => !part || part === "." || part === ".." || /[\\?#\u0000-\u001f]/.test(part))) return "";
    return value;
  }

  function abbreviation(value) {
    return safeText(value, "BAND", 8).replace(/[^a-z0-9]/gi, "").slice(0, 5).toUpperCase() || "BAND";
  }

  function clamp(value, min, max) {
    return Math.max(min, Math.min(max, value));
  }

  function showToast(message) {
    const toast = $("#toast");
    toast.textContent = message;
    toast.classList.add("visible");
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(() => toast.classList.remove("visible"), 2600);
  }

  function persist(message = "") {
    try {
      localStorage.setItem(SAVE_KEY, JSON.stringify(state));
      if (message) showToast(message);
      return true;
    } catch (error) {
      showToast(`Could not save this show: ${error.message}`);
      return false;
    }
  }

  function readSaved() {
    try {
      const raw = localStorage.getItem(SAVE_KEY);
      if (!raw) return null;
      return validateShow(JSON.parse(raw));
    } catch (error) {
      showToast(`Could not load the saved show: ${error.message}`);
      return null;
    }
  }

  function readSnapshot() {
    try {
      const raw = localStorage.getItem(SNAPSHOT_KEY);
      if (!raw) return null;
      return validateShow(JSON.parse(raw));
    } catch (error) {
      showToast(`Could not load the saved show: ${error.message}`);
      return null;
    }
  }

  function saveShowSnapshot() {
    try {
      const serialized = JSON.stringify(state);
      localStorage.setItem(SAVE_KEY, serialized);
      localStorage.setItem(SNAPSHOT_KEY, serialized);
      showToast("Show saved in this browser.");
    } catch (error) {
      showToast(`Could not save this show: ${error.message}`);
    }
  }

  function validateShow(value) {
    if (!value || typeof value !== "object" || value.version !== 1 || !Array.isArray(value.formations)) {
      throw new Error("That file is not a supported Marching Band Ultimate show.");
    }
    if (value.formations.length > 16) throw new Error("A show can have up to 16 formations.");
    const allowed = new Set(["block", "arrow", "diamond", "star"]);
    const formations = value.formations.slice(0, 16).map((item) => {
      if (!item || !allowed.has(item.type)) throw new Error("The show contains an unknown formation.");
      const custom = Array.isArray(item.custom) && item.custom.length <= 120
        ? item.custom.map((point) => ({
          x: clamp(Number(point.x) || .5, .08, .92),
          y: clamp(Number(point.y) || .5, .12, .88)
        }))
        : null;
      return { name: safeText(item.name, "New formation", 28), type: item.type, custom };
    });
    if (!formations.length) throw new Error("A show needs at least one formation.");
    return {
      ...initialShow(),
      school: safeText(value.school, "Your School"),
      showTitle: safeText(value.showTitle, "Friday Night Lights"),
      division: ["FBS", "FCS", "D2", "High School"].includes(value.division) ? value.division : "FBS",
      opponent: safeText(value.opponent, "Rival U"),
      primary: validHex(value.primary) ? value.primary : "#E5B94F",
      accent: validHex(value.accent) ? value.accent : "#F5F1E7",
      schoolAbbreviation: abbreviation(value.schoolAbbreviation || value.school),
      schoolMascot: safeText(value.schoolMascot, "Marchers", 40),
      schoolConference: safeText(value.schoolConference, "", 48),
      fieldPath: safeFieldPath(value.fieldPath),
      opponentAbbreviation: abbreviation(value.opponentAbbreviation || value.opponent),
      opponentPrimary: validHex(value.opponentPrimary) ? value.opponentPrimary : "#B84B44",
      opponentFieldPath: safeFieldPath(value.opponentFieldPath),
      venue: value.venue === "away" ? "away" : "home",
      bandSize: [24, 40, 56, 72, 96, 120].includes(Number(value.bandSize)) ? Number(value.bandSize) : 56,
      tempo: clamp(Number(value.tempo) || 120, 72, 180),
      reputation: clamp(Number(value.reputation) || 0, 0, 999999),
      score: Array.isArray(value.score) && value.score.length === 2
        ? value.score.map((n) => clamp(Number(n) || 0, 0, 99))
        : [0, 0],
      quarter: clamp(Number(value.quarter) || 1, 1, 4),
      seconds: clamp(Number(value.seconds) || 900, 0, 900),
      formations,
      current: clamp(Number(value.current) || 0, 0, formations.length - 1),
      sound: value.sound === true
    };
  }

  function applyColors() {
    document.documentElement.style.setProperty("--primary-band", state.primary);
    document.documentElement.style.setProperty("--accent-band", state.accent);
    refs.primary.value = state.primary;
    refs.accent.value = state.accent;
    $("#primaryColorText").textContent = state.primary.toUpperCase();
    $("#accentColorText").textContent = state.accent.toUpperCase();
  }

  function syncInputs() {
    $("#showTitleInput").value = state.showTitle;
    refs.school.value = state.school;
    refs.division.value = state.division;
    refs.opponent.value = state.opponent;
    refs.bandSize.value = String(state.bandSize);
    refs.tempo.value = String(state.tempo);
    $("#tempoValue").textContent = String(state.tempo);
    refs.sound.setAttribute("aria-pressed", String(state.sound));
    refs.sound.innerHTML = `♫ <span>Sound ${state.sound ? "on" : "off"}</span>`;
    applyColors();
    renderLabels();
    renderFormationOptions();
    renderTimeline();
    renderSetlist();
    renderScore();
    renderReputation();
    resizeCanvas();
  }

  function renderLabels() {
    $("#schoolHeading").textContent = state.school;
    $("#showTitleDisplay").textContent = state.showTitle;
    $("#divisionHeading").textContent = state.division === "High School" ? "HIGH SCHOOL" : state.division;
    $("#bandHeading").textContent = `${state.bandSize} musicians`;
    $("#rosterCount").textContent = String(state.bandSize);
    $("#homeScoreName").textContent = state.school.toUpperCase();
    $("#opponentScoreName").textContent = state.opponent.toUpperCase();
    $("#teamInfo").textContent = state.schoolConference
      ? `${state.schoolConference} · ${state.schoolMascot}`
      : state.schoolMascot;
    $("#schoolCrest").textContent = state.schoolAbbreviation;
    $("#schoolCrest").title = `${state.school} ${state.schoolMascot}`;
    $("#schoolCrest").style.setProperty("--primary-band", state.primary);
    const venueButton = $("#venueToggleButton");
    venueButton.setAttribute("aria-pressed", String(state.venue === "away"));
    venueButton.innerHTML = `${state.venue === "away" ? "AWAY" : "HOME"} <span>field</span>`;
    $("#trackCount").textContent = String(state.formations.length).padStart(2, "0");
    const current = state.formations[state.current];
    const formationNameField = $("#formationNameInput");
    if (document.activeElement !== formationNameField) formationNameField.value = current?.name || "";
    $("#formationBadge").textContent = `${String(state.current + 1).padStart(2, "0")} / ${String(state.formations.length).padStart(2, "0")}`;
    if (current) refs.formation.value = String(state.current);
  }

  function renderFormationOptions() {
    refs.formation.replaceChildren(...state.formations.map((formation, index) => {
      const option = document.createElement("option");
      option.value = String(index);
      option.textContent = `${String(index + 1).padStart(2, "0")} · ${formation.name}`;
      return option;
    }));
    refs.formation.value = String(state.current);
  }

  function renderTimeline() {
    const timeline = $("#timeline");
    timeline.replaceChildren(...state.formations.map((formation, index) => {
      const button = document.createElement("button");
      button.type = "button";
      button.className = `timeline-card${index === state.current ? " active" : ""}`;
      button.setAttribute("aria-label", `Select formation ${index + 1}: ${formation.name}`);
      const preview = document.createElement("canvas");
      preview.className = "mini-field";
      preview.width = 240;
      preview.height = 96;
      const title = document.createElement("b");
      title.textContent = formation.name;
      const subtitle = document.createElement("small");
      subtitle.textContent = `${String(index + 1).padStart(2, "0")} · ${formation.type.toUpperCase()}`;
      button.append(preview, title, subtitle);
      button.addEventListener("click", () => selectFormation(index));
      timeline.append(button);
      drawMiniPreview(preview, formation, index);
      return button;
    }));
    renderLabels();
    $("#removeFormationButton").disabled = state.formations.length <= 1;
  }

  function renderSetlist() {
    const setlist = $("#setlist");
    setlist.replaceChildren(...state.formations.map((formation, index) => {
      const row = document.createElement("div");
      row.className = "setlist-row";
      const number = document.createElement("span");
      number.className = "track-number";
      number.textContent = String(index + 1).padStart(2, "0");
      const title = document.createElement("b");
      title.textContent = formation.name;
      const duration = document.createElement("small");
      duration.textContent = formation.type.toUpperCase();
      row.append(number, title, duration);
      return row;
    }));
  }

  function renderScore() {
    $("#homeScore").textContent = String(state.score[0]).padStart(2, "0");
    $("#opponentScore").textContent = String(state.score[1]).padStart(2, "0");
    $("#quarterLabel").textContent = `Q${state.quarter}`;
    const minutes = Math.floor(state.seconds / 60);
    const seconds = state.seconds % 60;
    $("#clockLabel").textContent = `${String(minutes).padStart(2, "0")}:${String(seconds).padStart(2, "0")}`;
    $("#downLabel").textContent = state.seconds < 420 ? "3RD & 6" : "1ST & 10";
    drawField();
  }

  function renderReputation() {
    $("#reputationValue").textContent = `${state.reputation} XP`;
    $("#reputationBar").style.width = `${state.reputation % 100}%`;
  }

  async function loadSchoolDirectory() {
    const request = ++directoryRequest;
    const path = state.division === "High School" ? "data/high-schools.json" : "data/colleges.json";
    const category = state.division === "High School" ? "high-school programs" : `${state.division} programs`;
    $("#schoolDirectoryHint").textContent = `Loading ${category}…`;
    try {
      const response = await fetch(path);
      if (!response.ok) throw new Error(`School directory request failed (${response.status}).`);
      const entries = await response.json();
      if (request !== directoryRequest) return;
      if (!Array.isArray(entries)) throw new Error("The school directory has an invalid format.");
      schoolDirectory = entries.filter((entry) => state.division === "High School" ? entry.level === "HS" : entry.level === state.division);
      const count = schoolDirectory.length.toLocaleString();
      $("#schoolDirectoryHint").textContent = `${count} ${category} included · custom school names welcome.`;
      updateSchoolSuggestions();
      const currentEntry = findDirectoryEntry(state.school);
      if (currentEntry && (!state.fieldPath || state.fieldPath !== currentEntry.field)) {
        applySchoolEntry(currentEntry);
      } else {
        loadStadiumArt();
      }
    } catch (error) {
      if (request !== directoryRequest) return;
      schoolDirectory = [];
      $("#schoolDirectoryHint").textContent = `Directory unavailable: ${error.message} You can still type any school name.`;
      loadStadiumArt();
    }
  }

  function updateSchoolSuggestions(input = refs.school) {
    const query = input.value.trim().toLocaleLowerCase();
    const list = $("#schoolDirectory");
    list.replaceChildren();
    if (query.length < 2) return;
    const matches = schoolDirectory
      .filter((entry) => `${entry.name} ${entry.state}`.toLocaleLowerCase().includes(query))
      .slice(0, 25);
    list.replaceChildren(...matches.map((entry) => {
      const option = document.createElement("option");
      option.value = `${entry.name}, ${entry.state}`;
      return option;
    }));
  }

  function findDirectoryEntry(value) {
    const query = value.trim().toLocaleLowerCase();
    return schoolDirectory.find((entry) =>
      `${entry.name}, ${entry.state}`.toLocaleLowerCase() === query ||
      entry.name.toLocaleLowerCase() === query
    );
  }

  function fieldAssetUrl(path) {
    const safePath = safeFieldPath(path);
    if (!safePath) return "";
    return `${FIELD_ASSET_ROOT}/${safePath.split("/").map(encodeURIComponent).join("/")}`;
  }

  function loadStadiumArt() {
    const request = ++stadiumRequest;
    stadiumImage = null;
    const notice = $("#fieldArtNotice");
    const selectedField = state.venue === "away"
      ? { path: state.opponentFieldPath, name: state.opponent, shared: state.division === "High School" }
      : { path: state.fieldPath, name: state.school, shared: state.division === "High School" };
    if (!selectedField.path) {
      notice.textContent = `Retro field template · ${state.venue === "away" ? "rival" : "home"} stadium art is unavailable.`;
      notice.hidden = false;
      drawField();
      return;
    }
    notice.textContent = selectedField.shared
      ? `Loading shared ${state.venue === "away" ? "rival" : "home"} high-school stadium art…`
      : `Loading ${selectedField.name} stadium art…`;
    notice.hidden = false;
    const image = new Image();
    image.decoding = "async";
    image.onload = () => {
      if (request !== stadiumRequest) return;
      stadiumImage = image;
      notice.textContent = selectedField.shared
        ? "Shared high-school stadium field."
        : `${selectedField.name} stadium field.`;
      drawField();
    };
    image.onerror = () => {
      if (request !== stadiumRequest) return;
      stadiumImage = null;
      notice.textContent = "Team stadium art unavailable; showing the retro field template instead.";
      drawField();
    };
    image.src = fieldAssetUrl(selectedField.path);
  }

  function applySchoolEntry(entry, updateName = true) {
    if (updateName) state.school = entry.name;
    state.schoolAbbreviation = abbreviation(entry.abbreviation || entry.name);
    state.schoolMascot = safeText(entry.mascot, "Marchers", 40);
    state.schoolConference = safeText(entry.conference, "", 48);
    state.fieldPath = safeFieldPath(entry.field);
    if (validHex(entry.primary)) state.primary = entry.primary.toUpperCase();
    if (validHex(entry.accent)) state.accent = entry.accent.toUpperCase();
    applyColors();
    renderLabels();
    loadStadiumArt();
    persist();
  }

  function applyOpponentEntry(entry) {
    state.opponent = entry.name;
    state.opponentAbbreviation = abbreviation(entry.abbreviation || entry.name);
    state.opponentPrimary = validHex(entry.primary) ? entry.primary.toUpperCase() : "#B84B44";
    state.opponentFieldPath = safeFieldPath(entry.field);
    refs.opponent.value = state.opponent;
    renderLabels();
    if (state.venue === "away") loadStadiumArt();
    else renderScore();
    persist();
  }

  function selectFormation(index, animate = true) {
    if (!Number.isInteger(index) || index < 0 || index >= state.formations.length) return;
    if (animate) {
      transitionFrom = currentPositions();
      transitionStarted = performance.now();
    }
    state.current = index;
    renderFormationOptions();
    renderTimeline();
    persist();
    drawField();
  }

  function createPositions(formation, count, width, height) {
    const area = drillArea(width, height);
    if (formation.custom && formation.custom.length === count) {
      return formation.custom.map((point) => ({
        x: area.left + point.x * area.width,
        y: area.top + point.y * area.height
      }));
    }
    const out = [];
    const cols = Math.max(5, Math.ceil(Math.sqrt(count * 1.7)));
    const rows = Math.ceil(count / cols);
    const centerX = area.left + area.width * .5;
    const centerY = area.top + area.height * .5;
    for (let i = 0; i < count; i++) {
      const row = Math.floor(i / cols);
      const col = i % cols;
      const x = area.left + area.width * (.23 + .54 * (col + .5) / cols);
      const y = area.top + area.height * (.26 + .48 * (row + .5) / rows);
      let point = { x, y };
      if (formation.type === "arrow") {
        const side = i % 2 === 0 ? -1 : 1;
        const rank = Math.floor(i / 2);
        const span = (rank % Math.ceil(count / 2)) / Math.ceil(count / 2);
        const depth = Math.floor(rank / Math.ceil(count / 2));
        point = { x: centerX + side * area.width * (.035 + span * .29), y: centerY - area.height * .14 + depth * area.height * .055 + span * area.height * .23 };
      } else if (formation.type === "diamond") {
        const angle = i * 2.399963;
        const radius = Math.sqrt((i + .5) / count);
        point = { x: centerX + Math.cos(angle) * area.width * .25 * radius, y: centerY + Math.sin(angle) * area.height * .36 * radius };
      } else if (formation.type === "star") {
        const angle = (i / count) * Math.PI * 2 - Math.PI / 2;
        const radius = .11 + .16 * ((i % 6) / 5);
        point = { x: centerX + Math.cos(angle) * area.width * radius, y: centerY + Math.sin(angle) * area.height * radius };
      }
      out.push({
        x: clamp(point.x, area.left + area.width * .06, area.left + area.width * .94),
        y: clamp(point.y, area.top + area.height * .06, area.top + area.height * .94)
      });
    }
    return out;
  }

  function drillArea(width, height) {
    return { left: width * .12, top: height * .265, width: width * .76, height: height * .47 };
  }

  function currentPositions() {
    return createPositions(state.formations[state.current], state.bandSize, canvas.width, canvas.height);
  }

  function performerColor(index) {
    return index % 5 === 0 ? state.accent : state.primary;
  }

  function drawField() {
    const { width, height } = canvas;
    if (!width || !height) return;
    ctx.clearRect(0, 0, width, height);
    ctx.imageSmoothingEnabled = false;
    ctx.fillStyle = "#19251c";
    ctx.fillRect(0, 0, width, height);
    if (stadiumImage) {
      const imageHeight = width * stadiumImage.naturalHeight / stadiumImage.naturalWidth;
      ctx.drawImage(stadiumImage, 0, (height - imageHeight) / 2, width, imageHeight);
    } else {
      drawRetroField(width, height);
    }
    drawPixelScoreboard(width, height);
    const formation = state.formations[state.current];
    let positions = createPositions(formation, state.bandSize, width, height);
    if (transitionFrom && transitionFrom.length === positions.length) {
      const t = clamp((performance.now() - transitionStarted) / 800, 0, 1);
      const eased = 1 - Math.pow(1 - t, 3);
      positions = positions.map((point, index) => ({
        x: transitionFrom[index].x + (point.x - transitionFrom[index].x) * eased,
        y: transitionFrom[index].y + (point.y - transitionFrom[index].y) * eased
      }));
      if (t >= 1) transitionFrom = null;
    }
    if (dragging >= 0 && dragPositions) positions = dragPositions;
    positions.forEach((point, index) => {
      const unit = Math.max(2, Math.round(width / 300));
      const spriteWidth = unit * 2;
      const spriteHeight = unit * 3;
      const px = Math.round(point.x - spriteWidth / 2);
      const py = Math.round(point.y - unit / 2);
      ctx.fillStyle = "rgba(7,12,8,.75)";
      ctx.fillRect(px, py, spriteWidth + unit, spriteHeight + unit);
      ctx.fillStyle = performerColor(index);
      ctx.fillRect(px, py, spriteWidth, spriteHeight);
      ctx.fillStyle = "#f4e5bb";
      ctx.fillRect(px - unit, py, spriteWidth + unit * 2, unit);
      ctx.fillStyle = state.accent;
      ctx.fillRect(px + unit / 2, py + unit, unit, unit);
      if (index === dragging) {
        ctx.strokeStyle = "#fff8d8";
        ctx.lineWidth = unit;
        ctx.strokeRect(point.x - spriteWidth, point.y - spriteWidth, spriteWidth * 2, spriteHeight * 2);
      }
    });
    if (transitionFrom || dragging >= 0) animationFrame = requestAnimationFrame(drawField);
  }

  function drawRetroField(width, height) {
    const left = width * .12;
    const top = height * .265;
    const fieldWidth = width * .76;
    const fieldHeight = height * .47;
    ctx.fillStyle = "#26372b";
    ctx.fillRect(0, 0, width, top);
    ctx.fillRect(0, top + fieldHeight, width, height - top - fieldHeight);
    const crowdStep = Math.max(7, width / 100);
    for (let x = 0; x < width; x += crowdStep) {
      ctx.fillStyle = ["#d0b85e", "#d9d4b8", "#5c8bb4", "#bc6a56"][Math.floor(x / crowdStep) % 4];
      ctx.fillRect(x, height * .08, Math.max(2, width / 240), height * .08);
      ctx.fillRect(x, height * .85, Math.max(2, width / 240), height * .08);
    }
    ctx.fillStyle = state.primary;
    ctx.fillRect(left - width * .055, top, width * .055, fieldHeight);
    ctx.fillStyle = state.opponentPrimary;
    ctx.fillRect(left + fieldWidth, top, width * .055, fieldHeight);
    for (let i = 0; i < 10; i++) {
      ctx.fillStyle = i % 2 ? "#3d7947" : "#43804b";
      ctx.fillRect(left + fieldWidth * i / 10, top, fieldWidth / 10, fieldHeight);
    }
    ctx.strokeStyle = "rgba(248,242,212,.8)";
    ctx.lineWidth = Math.max(2, width / 500);
    ctx.strokeRect(left, top, fieldWidth, fieldHeight);
    for (let i = 1; i < 10; i++) {
      const x = left + fieldWidth * i / 10;
      ctx.fillRect(x - ctx.lineWidth / 2, top, ctx.lineWidth, fieldHeight);
    }
    ctx.fillStyle = "#f0e7ca";
    ctx.font = `900 ${Math.max(8, width / 100)}px ui-monospace, monospace`;
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    for (let i = 1; i < 10; i++) {
      const x = left + fieldWidth * i / 10;
      const yard = Math.min(i, 10 - i) * 10;
      ctx.fillText(String(yard), x, top + fieldHeight * .2);
      ctx.fillText(String(yard), x, top + fieldHeight * .8);
    }
  }

  function drawPixelScoreboard(width, height) {
    const boxWidth = Math.min(width * .68, 760);
    const boxHeight = Math.max(30, Math.round(width / 40));
    const x = (width - boxWidth) / 2;
    const y = Math.max(3, height * .018);
    const teamWidth = boxWidth * .28;
    const scoreWidth = boxWidth * .105;
    ctx.fillStyle = "#10150f";
    ctx.fillRect(x, y, boxWidth, boxHeight);
    ctx.strokeStyle = "#e7dcb6";
    ctx.lineWidth = Math.max(2, width / 600);
    ctx.strokeRect(x, y, boxWidth, boxHeight);
    ctx.fillStyle = state.primary;
    ctx.fillRect(x + 2, y + 2, teamWidth - 2, boxHeight - 4);
    ctx.fillStyle = state.opponentPrimary;
    ctx.fillRect(x + boxWidth - teamWidth + 2, y + 2, teamWidth - 4, boxHeight - 4);
    ctx.fillStyle = "#f8f2dc";
    ctx.textBaseline = "middle";
    ctx.textAlign = "center";
    ctx.font = `900 ${Math.max(10, width / 100)}px ui-monospace, monospace`;
    ctx.fillText(state.schoolAbbreviation, x + teamWidth / 2, y + boxHeight / 2);
    ctx.fillText(state.opponentAbbreviation, x + boxWidth - teamWidth / 2, y + boxHeight / 2);
    ctx.font = `900 ${Math.max(13, width / 72)}px ui-monospace, monospace`;
    ctx.fillText(String(state.score[0]).padStart(2, "0"), x + teamWidth + scoreWidth / 2, y + boxHeight / 2);
    ctx.fillText(String(state.score[1]).padStart(2, "0"), x + boxWidth - teamWidth - scoreWidth / 2, y + boxHeight / 2);
    ctx.font = `800 ${Math.max(8, width / 135)}px ui-monospace, monospace`;
    ctx.fillText(`Q${state.quarter}  ${String(Math.floor(state.seconds / 60)).padStart(2, "0")}:${String(state.seconds % 60).padStart(2, "0")}`, x + boxWidth / 2, y + boxHeight / 2);
  }

  function drawMiniPreview(preview, formation) {
    const mini = preview.getContext("2d");
    mini.fillStyle = "#26372b";
    mini.fillRect(0, 0, preview.width, preview.height);
    mini.fillStyle = "#397343";
    mini.fillRect(preview.width * .12, preview.height * .265, preview.width * .76, preview.height * .47);
    for (let i = 1; i < 10; i++) {
      mini.fillStyle = "rgba(241,245,224,.48)";
      mini.fillRect(preview.width * (.12 + .76 * i / 10), preview.height * .265, 1, preview.height * .47);
    }
    const positions = createPositions(formation, Math.min(36, state.bandSize), preview.width, preview.height);
    positions.forEach((point, index) => {
      mini.fillStyle = index % 4 === 0 ? state.accent : state.primary;
      mini.fillRect(point.x - 2, point.y - 2, 4, 5);
    });
  }

  function resizeCanvas() {
    const rect = canvas.getBoundingClientRect();
    if (!rect.width) return;
    const ratio = Math.min(window.devicePixelRatio || 1, 2);
    const width = Math.round(rect.width * ratio);
    const height = Math.round(rect.width * 340 / 1200 * ratio);
    if (canvas.width !== width || canvas.height !== height) {
      canvas.width = width;
      canvas.height = height;
      drawField();
    }
  }

  function pointerCoordinates(event) {
    const rect = canvas.getBoundingClientRect();
    return {
      x: (event.clientX - rect.left) / rect.width * canvas.width,
      y: (event.clientY - rect.top) / rect.height * canvas.height
    };
  }

  canvas.addEventListener("pointerdown", (event) => {
    const point = pointerCoordinates(event);
    const positions = currentPositions();
    const radius = Math.max(16, canvas.width / 28);
    let closest = -1;
    let distance = radius;
    positions.forEach((p, index) => {
      const d = Math.hypot(p.x - point.x, p.y - point.y);
      if (d < distance) { distance = d; closest = index; }
    });
    if (closest < 0) return;
    dragging = closest;
    dragPositions = positions;
    canvas.setPointerCapture(event.pointerId);
    drawField();
  });
  canvas.addEventListener("pointermove", (event) => {
    if (dragging < 0 || !dragPositions) return;
    const point = pointerCoordinates(event);
    const area = drillArea(canvas.width, canvas.height);
    const marginX = area.width * .04;
    const marginY = area.height * .04;
    dragPositions[dragging] = {
      x: clamp(point.x, area.left + marginX, area.left + area.width - marginX),
      y: clamp(point.y, area.top + marginY, area.top + area.height - marginY)
    };
    drawField();
  });
  function finishDrag() {
    if (dragging < 0 || !dragPositions) return;
    const formation = state.formations[state.current];
    const area = drillArea(canvas.width, canvas.height);
    formation.custom = dragPositions.map((point) => ({
      x: (point.x - area.left) / area.width,
      y: (point.y - area.top) / area.height
    }));
    dragging = -1;
    dragPositions = null;
    renderTimeline();
    persist();
    drawField();
  }
  canvas.addEventListener("pointerup", finishDrag);
  canvas.addEventListener("pointercancel", finishDrag);

  function selectView(view) {
    activeView = view;
    document.querySelectorAll(".nav-link").forEach((button) => {
      const selected = button.dataset.view === view;
      button.classList.toggle("active", selected);
      button.setAttribute("aria-current", selected ? "page" : "false");
    });
    document.querySelectorAll("[data-view-panel]").forEach((panel) => {
      panel.hidden = panel.dataset.viewPanel !== view;
    });
    $("#modeTag").textContent = view === "builder" ? "SHOW DESIGNER" : view === "gameday" ? "GAME DAY" : "BAND CAMP";
    $("#canvasHint").innerHTML = view === "gameday" ? "<span>♫</span> Call a cue or play the halftime show" : "<span>↖</span> Drag a marcher to edit the drill";
    if (view === "gameday") showGameMessage("Ready for kickoff. Call the band!");
    if (view === "bandcamp") showCampMessage("Pick a challenge to earn season reputation.");
  }

  function showGameMessage(text) {
    $("#gameLog").textContent = text;
  }

  function showCampMessage(text) {
    const result = $("#challengeResult");
    result.hidden = false;
    result.textContent = text;
  }

  function ensureAudio() {
    if (!state.sound) return null;
    const AudioCtor = window.AudioContext || window.webkitAudioContext;
    if (!AudioCtor) {
      showToast("Generated audio is not supported in this browser.");
      return null;
    }
    if (!audioContext) audioContext = new AudioCtor();
    if (audioContext.state === "suspended") audioContext.resume();
    return audioContext;
  }

  function playCue(name) {
    const audio = ensureAudio();
    if (!audio) return;
    const notes = cueSongs[name] || cueSongs.pregame;
    const beat = 60 / state.tempo;
    const now = audio.currentTime + .04;
    notes.forEach((frequency, index) => {
      const start = now + index * beat * .48;
      const oscillator = audio.createOscillator();
      const gain = audio.createGain();
      oscillator.type = name === "defense" ? "triangle" : "square";
      oscillator.frequency.setValueAtTime(frequency, start);
      gain.gain.setValueAtTime(.0001, start);
      gain.gain.exponentialRampToValueAtTime(.055, start + .015);
      gain.gain.exponentialRampToValueAtTime(.0001, start + beat * .38);
      oscillator.connect(gain);
      gain.connect(audio.destination);
      oscillator.start(start);
      oscillator.stop(start + beat * .4);
    });
  }

  const cueMessages = {
    pregame: "The stands are filling up. Hit them with a stand tune!",
    kickoff: "Kickoff! Brass up, percussion driving!",
    defense: "It's third down. Get loud and bring the pressure!",
    touchdown: "TOUCHDOWN! Play the fight song!",
    halftime: "Halftime is yours. Send the show onto the field!",
    timeout: "Timeout on the field. Keep the energy high.",
    fight: "The fight song is ringing through the stadium!"
  };

  function callCue(name) {
    if (name === "touchdown") state.score[0] = Math.min(99, state.score[0] + 7);
    if (name === "halftime") startShow(true);
    playCue(name === "touchdown" ? "fight" : name);
    renderScore();
    showGameMessage(cueMessages[name] || cueMessages.pregame);
    state.reputation += name === "halftime" ? 5 : 1;
    renderReputation();
    persist();
  }

  function startShow(fromGame = false) {
    if (showTimer) {
      window.clearInterval(showTimer);
      showTimer = 0;
      $("#playShowButton").innerHTML = "<span aria-hidden=\"true\">▶</span> Play show";
      return;
    }
    if (fromGame) showGameMessage("Halftime show underway! The crowd is on its feet.");
    else showToast("Showtime! Formation changes follow the beat.");
    playCue("pregame");
    $("#playShowButton").innerHTML = "<span aria-hidden=\"true\">Ⅱ</span> Stop show";
    selectFormation((state.current + 1) % state.formations.length);
    showTimer = window.setInterval(() => {
      if (activeView === "gameday") showGameMessage(`Show in progress · ${state.formations[state.current].name}`);
      const next = (state.current + 1) % state.formations.length;
      selectFormation(next);
      playCue(next === state.formations.length - 1 ? "fight" : "pregame");
      if (next === 0) {
        state.reputation += 10;
        renderReputation();
        persist();
      }
    }, Math.max(900, (60 / state.tempo) * 4 * 1000));
  }

  function addFormation() {
    if (state.formations.length >= 16) {
      showToast("A show can have up to 16 formations.");
      return;
    }
    const types = ["block", "arrow", "diamond", "star"];
    const type = types[state.formations.length % types.length];
    const names = { block: "New Block", arrow: "New Arrow", diamond: "New Diamond", star: "New Finale" };
    state.formations.push({ name: names[type], type, custom: null });
    selectFormation(state.formations.length - 1, false);
    showToast("Formation added. Drag performers to edit it.");
  }

  function removeFormation() {
    if (state.formations.length <= 1) {
      showToast("A show needs at least one formation.");
      return;
    }
    state.formations.splice(state.current, 1);
    state.current = Math.min(state.current, state.formations.length - 1);
    transitionFrom = null;
    syncInputs();
    persist("Formation removed.");
  }

  function shuffleFormations() {
    if (state.formations.length < 2) return;
    const current = state.formations[state.current];
    for (let i = state.formations.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [state.formations[i], state.formations[j]] = [state.formations[j], state.formations[i]];
    }
    state.current = state.formations.indexOf(current);
    syncInputs();
    persist("Show order shuffled.");
  }

  function updateGameClock() {
    state.seconds -= 900;
    if (state.seconds <= 0) {
      if (state.quarter >= 4) {
        state.quarter = 1;
        state.seconds = 900;
        state.score = [0, 0];
        showGameMessage("Final whistle. A new game is ready!");
      } else {
        state.quarter += 1;
        state.seconds = 900;
        showGameMessage(`Quarter ${state.quarter}. Call the band!`);
      }
    } else {
      showGameMessage("Clock advanced. Keep the stands rocking!");
    }
    renderScore();
    persist();
  }

  function startChallenge(name) {
    window.clearTimeout(challengeTimer);
    challengeActive = name;
    challengeHits = 0;
    const result = $("#challengeResult");
    result.hidden = false;
    if (name === "tempo") {
      const target = 120;
      result.textContent = `Tempo Lock: set the tempo to exactly ${target} BPM.`;
      challengeTimer = window.setTimeout(() => {
        if (challengeActive !== name) return;
        result.textContent = "Challenge timed out. Try again and lock the beat!";
        challengeActive = "";
      }, 12000);
      return;
    }
    if (name === "drill") {
      result.textContent = `Clean Formation: select the next ${Math.min(4, state.formations.length)} formations in order.`;
      challengeHits = 0;
      challengeExpected = (state.current + 1) % state.formations.length;
      challengeTimer = window.setTimeout(() => {
        if (challengeActive !== name) return;
        result.textContent = "Challenge timed out. Keep practicing your drill!";
        challengeActive = "";
      }, 20000);
      return;
    }
    result.textContent = "Game-day Captain: call Defense, then Touchdown!";
    challengeHits = 0;
    challengeTimer = window.setTimeout(() => {
      if (challengeActive !== name) return;
      result.textContent = "Challenge timed out. Take another shot at game day!";
      challengeActive = "";
    }, 15000);
  }

  function completeChallenge(message) {
    if (!challengeActive) return;
    window.clearTimeout(challengeTimer);
    challengeActive = "";
    state.reputation += 25;
    renderReputation();
    $("#challengeResult").textContent = `${message} +25 season reputation!`;
    showToast("Challenge complete · +25 XP");
    persist();
  }

  function downloadShow() {
    const blob = new Blob([JSON.stringify(state, null, 2)], { type: "application/json" });
    const link = document.createElement("a");
    link.href = URL.createObjectURL(blob);
    link.download = `${state.school.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "my-band"}-show.json`;
    link.click();
    window.setTimeout(() => URL.revokeObjectURL(link.href), 1000);
    showToast("Show exported as a JSON file.");
  }

  function applyShow(incoming) {
    const validated = validateShow(incoming);
    Object.assign(state, validated);
    syncInputs();
    loadSchoolDirectory();
    persist("Show loaded.");
  }

  refs.school.addEventListener("input", () => {
    state.school = safeText(refs.school.value, "Your School");
    if (!findDirectoryEntry(state.school) && state.fieldPath) {
      state.fieldPath = "";
      loadStadiumArt();
    }
    renderLabels();
    updateSchoolSuggestions();
    persist();
  });
  refs.school.addEventListener("change", () => {
    const entry = findDirectoryEntry(refs.school.value);
    if (entry) {
      applySchoolEntry(entry);
      return;
    }
    state.schoolAbbreviation = abbreviation(state.school);
    state.schoolMascot = "Marchers";
    state.schoolConference = "";
    state.fieldPath = "";
    renderLabels();
    loadStadiumArt();
    persist();
  });
  $("#showTitleInput").addEventListener("input", () => {
    state.showTitle = safeText($("#showTitleInput").value, "Friday Night Lights");
    persist();
  });
  $("#formationNameInput").addEventListener("input", () => {
    const formation = state.formations[state.current];
    formation.name = safeText($("#formationNameInput").value, "New formation", 28);
    renderFormationOptions();
    renderTimeline();
    persist();
  });
  refs.division.addEventListener("change", () => {
    state.division = refs.division.value;
    state.schoolAbbreviation = abbreviation(state.school);
    state.schoolMascot = "Marchers";
    state.schoolConference = "";
    state.fieldPath = "";
    state.opponentFieldPath = "";
    renderLabels();
    loadStadiumArt();
    loadSchoolDirectory();
    persist();
  });
  refs.opponent.addEventListener("input", () => {
    state.opponent = safeText(refs.opponent.value, "Rival U");
    state.opponentAbbreviation = abbreviation(state.opponent);
    state.opponentFieldPath = "";
    state.opponentPrimary = "#B84B44";
    renderScore();
    updateSchoolSuggestions(refs.opponent);
    if (state.venue === "away") loadStadiumArt();
    persist();
  });
  refs.opponent.addEventListener("change", () => {
    const entry = findDirectoryEntry(refs.opponent.value);
    if (entry) {
      applyOpponentEntry(entry);
      return;
    }
    state.opponent = safeText(refs.opponent.value, "Rival U");
    state.opponentAbbreviation = abbreviation(state.opponent);
    state.opponentPrimary = "#B84B44";
    state.opponentFieldPath = "";
    renderLabels();
    if (state.venue === "away") loadStadiumArt();
    else renderScore();
    persist();
  });
  refs.primary.addEventListener("input", () => { state.primary = refs.primary.value.toUpperCase(); applyColors(); renderTimeline(); drawField(); persist(); });
  refs.accent.addEventListener("input", () => { state.accent = refs.accent.value.toUpperCase(); applyColors(); renderTimeline(); drawField(); persist(); });
  $("#venueToggleButton").addEventListener("click", () => {
    state.venue = state.venue === "home" ? "away" : "home";
    renderLabels();
    loadStadiumArt();
    persist();
  });
  refs.bandSize.addEventListener("change", () => {
    state.bandSize = Number(refs.bandSize.value);
    state.formations.forEach((formation) => { formation.custom = null; });
    renderLabels();
    renderTimeline();
    drawField();
    persist();
  });
  refs.tempo.addEventListener("input", () => {
    state.tempo = Number(refs.tempo.value);
    $("#tempoValue").textContent = String(state.tempo);
    if (challengeActive === "tempo" && state.tempo === 120) completeChallenge("Tempo locked");
    persist();
  });
  refs.formation.addEventListener("change", () => selectFormation(Number(refs.formation.value)));
  refs.sound.addEventListener("click", () => {
    state.sound = !state.sound;
    refs.sound.setAttribute("aria-pressed", String(state.sound));
    refs.sound.innerHTML = `♫ <span>Sound ${state.sound ? "on" : "off"}</span>`;
    if (state.sound) playCue("pregame");
    persist(state.sound ? "Generated band audio is on." : "Generated band audio is off.");
  });
  document.querySelectorAll(".nav-link").forEach((button) => button.addEventListener("click", () => selectView(button.dataset.view)));
  document.querySelectorAll("[data-cue]").forEach((button) => button.addEventListener("click", () => {
    const cue = button.dataset.cue;
    callCue(cue);
    if (challengeActive === "game" && cue === "defense" && challengeHits === 0) {
      challengeHits = 1;
      $("#challengeResult").textContent = "Defense called. Now call Touchdown!";
    } else if (challengeActive === "game" && cue === "touchdown" && challengeHits === 1) completeChallenge("Game-day captain");
  }));
  document.querySelectorAll("[data-challenge]").forEach((button) => button.addEventListener("click", () => {
    const challenge = button.dataset.challenge;
    if (challenge === "game") selectView("gameday");
    if (challenge === "tempo") selectView("builder");
    startChallenge(challenge);
  }));
  $("#playShowButton").addEventListener("click", () => startShow());
  $("#addFormationButton").addEventListener("click", addFormation);
  $("#removeFormationButton").addEventListener("click", removeFormation);
  $("#shuffleShowButton").addEventListener("click", shuffleFormations);
  $("#centerButton").addEventListener("click", () => {
    const positions = currentPositions();
    const center = positions.reduce((sum, point) => ({ x: sum.x + point.x / positions.length, y: sum.y + point.y / positions.length }), { x: 0, y: 0 });
    const offsetX = canvas.width / 2 - center.x;
    const offsetY = canvas.height / 2 - center.y;
    const area = drillArea(canvas.width, canvas.height);
    state.formations[state.current].custom = positions.map((point) => ({
      x: (clamp(point.x + offsetX, area.left + area.width * .04, area.left + area.width * .96) - area.left) / area.width,
      y: (clamp(point.y + offsetY, area.top + area.height * .04, area.top + area.height * .96) - area.top) / area.height
    }));
    renderTimeline();
    drawField();
    persist("Formation centered on the field.");
  });
  $("#clearButton").addEventListener("click", () => {
    state.formations[state.current].custom = null;
    renderTimeline();
    drawField();
    persist("Current formation reset.");
  });
  $("#advanceGameButton").addEventListener("click", updateGameClock);
  $("#saveButton").addEventListener("click", saveShowSnapshot);
  $("#exportButton").addEventListener("click", downloadShow);
  $("#loadButton").addEventListener("click", () => {
    const savedShow = readSnapshot();
    if (savedShow) applyShow(savedShow);
    else showToast("There is no manually saved show in this browser yet.");
  });
  $("#importButton").addEventListener("click", () => $("#importInput").click());
  $("#importInput").addEventListener("change", async (event) => {
    const file = event.target.files?.[0];
    if (!file) return;
    try {
      if (file.size > 200000) throw new Error("Show files must be smaller than 200 KB.");
      applyShow(JSON.parse(await file.text()));
    } catch (error) {
      showToast(`Could not load show: ${error.message}`);
    } finally {
      event.target.value = "";
    }
  });
  window.addEventListener("resize", resizeCanvas);
  document.addEventListener("visibilitychange", () => {
    if (document.hidden && showTimer) {
      window.clearInterval(showTimer);
      showTimer = 0;
      $("#playShowButton").innerHTML = "<span aria-hidden=\"true\">▶</span> Play show";
    }
  });
  document.addEventListener("keydown", (event) => {
    if (event.altKey && event.key === "ArrowRight") selectFormation((state.current + 1) % state.formations.length);
    if (event.altKey && event.key === "ArrowLeft") selectFormation((state.current - 1 + state.formations.length) % state.formations.length);
  });

  const originalSelectFormation = selectFormation;
  selectFormation = function wrappedSelectFormation(index, animate = true) {
    originalSelectFormation(index, animate);
    if (challengeActive === "drill") {
      if (index === challengeExpected) {
        challengeHits += 1;
        challengeExpected = (challengeExpected + 1) % state.formations.length;
        if (challengeHits >= Math.min(4, state.formations.length)) completeChallenge("Drill completed");
      } else {
        challengeHits = 0;
        challengeExpected = (index + 1) % state.formations.length;
        $("#challengeResult").textContent = `Formation order reset. Select ${state.formations[challengeExpected].name} next.`;
      }
    }
  };

  const saved = readSaved();
  if (saved) Object.assign(state, saved);
  syncInputs();
  renderScore();
  drawField();
  loadSchoolDirectory();
  if ("ResizeObserver" in window) new ResizeObserver(resizeCanvas).observe(canvas);
})();
