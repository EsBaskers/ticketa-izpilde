(function () {
  const NICK_KEY = "arcade-night-nick";
  const GAMES = [
    { id: 1, name: "Kosmosa skrējiens", hint: "Bultiņas vai pele. Izvairies no akmeņiem un ker dzeltenos punktus." },
    { id: 2, name: "Ķieģeļu siena", hint: "Bultiņas vai pele kustina dēli. Atstarpe, klikšķis vai Sākt palaiž bumbu." },
    { id: 3, name: "Čūska", hint: "Bultiņas. Neieskrien sienā un sevī." },
  ];
  const Input = {
    held: {},
    pressed: [],
    pointerX: null,
    pointerInside: false,
    take() {
      return this.pressed.splice(0);
    },
    reset() {
      this.held = {};
      this.pressed = [];
      this.pointerX = null;
      this.pointerInside = false;
    },
  };

  let stopGame = null;
  let activeId = null;
  let startedAt = 0;
  let clock = null;
  let ended = false;
  let boardScope = "season";
  let board = null;

  const $ = (sel) => document.querySelector(sel);

  async function refresh() {
    const response = await fetch("/api/leaderboard");
    if (!response.ok) throw new Error("leaderboard");
    board = await response.json();
    if (!Array.isArray(board.season_rows)) board.season_rows = board.season_rows ? [board.season_rows] : [];
    if (!Array.isArray(board.all_rows)) board.all_rows = board.all_rows ? [board.all_rows] : [];
    const status = $("#status");
    status.textContent = "tiešsaistē · " + board.season.name;
    status.classList.add("ok");
    $("#live-season").textContent = board.season.name;
    refreshBests();
    renderLive();
    if (!$("#board").hidden) renderBoard();
  }

  function nickname() {
    return $("#nick").value.trim();
  }

  function ranked(gameId, scope) {
    const rows = board ? (scope === "all" ? board.all_rows : board.season_rows) : [];
    return (rows || []).filter((row) => row.game_id === gameId);
  }

  function refreshBests() {
    const nick = nickname();
    document.querySelectorAll("[data-best]").forEach((el) => {
      const rows = ranked(Number(el.dataset.best), "all");
      if (!rows.length) {
        el.textContent = "Rekords: —";
        return;
      }
      const top = rows[0];
      const mine = rows.find((row) => row.nickname === nick);
      el.textContent = `Rekords: ${top.score} (${top.nickname})` + (mine ? ` · tavs ${mine.score}` : "");
    });
  }

  function show(screen) {
    $("#hall").hidden = screen !== "hall";
    $("#play").hidden = screen !== "play";
    $("#board").hidden = screen !== "board";
    $("#nav-hall").classList.toggle("on", screen === "hall");
    $("#nav-board").classList.toggle("on", screen === "board");
    if (screen === "hall") refresh().catch(showOffline);
    if (screen === "board") renderBoard();
  }

  function showOffline() {
    const status = $("#status");
    status.textContent = "nav savienojuma ar serveri";
    status.classList.remove("ok");
  }

  function clockText(seconds) {
    const m = Math.floor(seconds / 60);
    const s = seconds % 60;
    return m + ":" + String(s).padStart(2, "0");
  }

  function stopClock() {
    clearInterval(clock);
    clock = null;
  }

  function halt() {
    if (stopGame) stopGame();
    stopGame = null;
    stopClock();
    detachInput();
    Input.reset();
    document.body.classList.remove("mode-snake", "mode-breakout", "mode-runner");
  }

  function requireNick() {
    const input = $("#nick");
    const ok = nickname().length >= 2;
    input.classList.toggle("bad", !ok);
    if (!ok) input.focus();
    return ok;
  }

  function play(id) {
    if (!requireNick()) return;
    halt();
    ended = false;
    activeId = id;
    const game = GAMES.find((item) => item.id === id);
    $("#play-title").textContent = game.name;
    $("#hint").textContent = game.hint;
    $("#over").hidden = true;
    $("#hud-score").textContent = "0";
    $("#hud-time").textContent = "0:00";
    document.body.classList.add(id === 1 ? "mode-runner" : id === 2 ? "mode-breakout" : "mode-snake");
    show("play");
    const canvas = $("#game");
    attachInput(canvas);
    startedAt = Date.now();
    clock = setInterval(() => {
      const seconds = Math.floor((Date.now() - startedAt) / 1000);
      $("#hud-time").textContent = clockText(seconds);
    }, 250);
    stopGame = window.Games.start(id, canvas, Input, {
      hud(score) {
        $("#hud-score").textContent = String(score);
      },
      end(score, title) {
        finish(score, title).catch(showOffline);
      },
    });
    canvas.focus();
  }

  async function finish(score, title) {
    if (ended) return;
    ended = true;
    const duration = Math.max(1, Math.round((Date.now() - startedAt) / 1000));
    if (stopGame) stopGame();
    stopGame = null;
    stopClock();
    detachInput();
    $("#over-title").textContent = title || "Spēle galā";
    $("#over-score").textContent = score + " punkti · " + clockText(duration);
    $("#over-place").textContent = "Ierakstu līderos…";
    $("#hud-score").textContent = String(score);
    $("#hud-time").textContent = clockText(duration);
    $("#over").hidden = false;
    const saved = await postResult(activeId, score, duration);
    $("#over-place").textContent = saved.place + ". vieta sezonā " + saved.season;
    await refresh();
  }

  async function postResult(gameId, score, duration) {
    const response = await fetch("/api/results", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        nickname: nickname(),
        game_id: gameId,
        score,
        duration_seconds: duration,
      }),
    });
    if (!response.ok) throw new Error("save");
    return response.json();
  }

  function esc(text) {
    return String(text).replace(/[&<>"']/g, (ch) => ({
      "&": "&amp;",
      "<": "&lt;",
      ">": "&gt;",
      '"': "&quot;",
      "'": "&#39;",
    }[ch]));
  }

  function listHtml(rows) {
    const top = rows.slice(0, 8);
    if (!top.length) return `<li class="empty">Vēl nav rezultātu.</li>`;
    return top.map((row) => `<li><span>${esc(row.nickname)}<span class="who"> · ${clockText(row.duration_seconds)}</span></span><strong>${esc(row.score)}</strong></li>`).join("");
  }

  function renderLive() {
    $("#live-boards").innerHTML = GAMES.map((game) => {
      return `<article class="board"><h3>${game.name}</h3><ol>${listHtml(ranked(game.id, "season").slice(0, 5))}</ol></article>`;
    }).join("");
  }

  function renderBoard() {
    const season = board && board.season;
    $("#season-label").textContent = boardScope === "season" && season ? season.name : "Visi laiki";
    $("#season-dates").textContent = boardScope === "season" && season
      ? season.start + " — " + season.end
      : "Vecie rezultāti paliek šeit kopā ar jaunajām sezonām.";
    $("#tab-season").classList.toggle("on", boardScope === "season");
    $("#tab-all").classList.toggle("on", boardScope === "all");
    $("#boards").innerHTML = GAMES.map((game) => {
      return `<article class="board"><h3>${game.name}</h3><ol>${listHtml(ranked(game.id, boardScope))}</ol></article>`;
    }).join("");
  }

  const keyMap = {
    ArrowLeft: "left",
    ArrowRight: "right",
    ArrowUp: "up",
    ArrowDown: "down",
    a: "left",
    d: "right",
    w: "up",
    s: "down",
    A: "left",
    D: "right",
    W: "up",
    S: "down",
    " ": "action",
  };

  function onKeyDown(event) {
    const dir = keyMap[event.key];
    if (!dir) return;
    event.preventDefault();
    if (!event.repeat) Input.pressed.push(dir);
    Input.held[dir] = true;
  }

  function onKeyUp(event) {
    const dir = keyMap[event.key];
    if (!dir) return;
    Input.held[dir] = false;
  }

  function canvasPoint(canvas, event) {
    const rect = canvas.getBoundingClientRect();
    Input.pointerX = ((event.clientX - rect.left) / rect.width) * canvas.width;
    Input.pointerInside = true;
  }

  let canvasRef = null;

  function onPointerMove(event) {
    if (canvasRef) canvasPoint(canvasRef, event);
  }

  function onPointerDown(event) {
    if (!canvasRef) return;
    canvasPoint(canvasRef, event);
    Input.pressed.push("action");
  }

  function onPointerLeave() {
    Input.pointerInside = false;
  }

  function attachInput(canvas) {
    canvasRef = canvas;
    window.addEventListener("keydown", onKeyDown);
    window.addEventListener("keyup", onKeyUp);
    canvas.addEventListener("pointermove", onPointerMove);
    canvas.addEventListener("pointerdown", onPointerDown);
    canvas.addEventListener("pointerleave", onPointerLeave);
  }

  function detachInput() {
    window.removeEventListener("keydown", onKeyDown);
    window.removeEventListener("keyup", onKeyUp);
    if (canvasRef) {
      canvasRef.removeEventListener("pointermove", onPointerMove);
      canvasRef.removeEventListener("pointerdown", onPointerDown);
      canvasRef.removeEventListener("pointerleave", onPointerLeave);
    }
    canvasRef = null;
  }

  function bindPad() {
    document.querySelectorAll("#pad button").forEach((button) => {
      const dir = button.dataset.dir;
      button.addEventListener("pointerdown", (event) => {
        event.preventDefault();
        Input.held[dir] = true;
        Input.pressed.push(dir);
      });
      button.addEventListener("pointerup", () => {
        Input.held[dir] = false;
      });
      button.addEventListener("pointerleave", () => {
        Input.held[dir] = false;
      });
    });
  }

  function goHall() {
    halt();
    ended = false;
    show("hall");
  }

  function init() {
    const savedNick = localStorage.getItem(NICK_KEY);
    if (savedNick) $("#nick").value = savedNick;
    $("#nick").addEventListener("input", () => {
      localStorage.setItem(NICK_KEY, nickname());
      $("#nick").classList.remove("bad");
      refreshBests();
    });
    $("#nav-hall").addEventListener("click", goHall);
    $("#nav-board").addEventListener("click", () => {
      halt();
      show("board");
    });
    document.querySelectorAll("[data-play]").forEach((button) => {
      button.addEventListener("click", () => play(Number(button.dataset.play)));
    });
    $("#quit").addEventListener("click", goHall);
    $("#to-hall").addEventListener("click", goHall);
    $("#again").addEventListener("click", () => play(activeId));
    $("#tab-season").addEventListener("click", () => {
      boardScope = "season";
      renderBoard();
    });
    $("#tab-all").addEventListener("click", () => {
      boardScope = "all";
      renderBoard();
    });
    bindPad();
    document.querySelectorAll("canvas.poster").forEach((canvas) => {
      window.Games.poster(canvas, canvas.dataset.game);
    });
    refresh().catch(showOffline);
    setInterval(() => {
      if (!$("#play").hidden && $("#over").hidden) return;
      refresh().catch(showOffline);
    }, 4000);
  }

  init();
})();
