"use strict";
const byId = id => document.getElementById(id);
const canvas = byId("canvas");
const cinema = byId("cinema");
const film = cinema.querySelector("video");
const controls = byId("controls");
let running = false;
let starting = false;
let bootTimer;
const touch = matchMedia("(pointer: coarse)").matches && navigator.maxTouchPoints > 0;
document.body.classList.toggle("touch",touch);
const portrait=matchMedia("(orientation: portrait)");
portrait.addEventListener("change",() => {
  if(touch && running && portrait.matches) window.breakwaterPause?.();
});

for (const dialog of [controls,cinema]) {
  dialog.querySelector(".close").onclick = () => dialog.close();
  dialog.addEventListener("click", event => {
    if (event.target !== dialog) return;
    const b = dialog.getBoundingClientRect();
    if (event.clientX < b.left || event.clientX > b.right ||
        event.clientY < b.top || event.clientY > b.bottom) dialog.close();
  });
}
byId("guide").onclick = () => controls.showModal();
byId("watch").onclick = () => {
  cinema.showModal();
  film.currentTime = 0;
  film.play().catch(() => { /* Native controls remain available. */ });
};
cinema.addEventListener("close", () => film.pause());
byId("retry").onclick = () => location.reload();
canvas.addEventListener("contextmenu", event => event.preventDefault());

function fail(reason) {
  clearTimeout(bootTimer);
  starting = running = false;
  document.body.classList.remove("in-game");
  byId("loading").hidden = true;
  byId("problem").hidden = false;
  byId("message").textContent = reason;
  byId("actions").hidden = false;
  byId("play").hidden = true;
  byId("watch").disabled = false;
}
function loadEngine() {
  return new Promise((resolve, reject) => {
    const script = document.createElement("script");
    script.src = "game.js";
    script.onload = resolve;
    script.onerror = reject;
    document.head.append(script);
  });
}
function updateProgress(current,total) {
  const ratio = Math.max(0,Math.min(1,current / (total || 1)));
  const n = Math.max(byId("meter").value,Math.floor(ratio * 100));
  byId("meter").value = n;
  byId("percent").value = n + "%";
  if (n >= 99) byId("status").textContent = "Preparing the deck";
}
window.addEventListener("game-ready", () => {
  clearTimeout(bootTimer);
  running = true;
  starting = false;
  document.body.classList.add("in-game");
  if (controls.open) controls.close();
  canvas.focus({preventScroll:true});
});
document.addEventListener("pointerlockchange", () => {
  if (running && !document.pointerLockElement) window.breakwaterPause?.();
});
document.addEventListener("pointerlockerror", () => window.breakwaterPause?.());
canvas.addEventListener("webglcontextlost", () => fail("The graphics device stopped responding. Reload to restart the game."));
byId("play").addEventListener("click", async () => {
  if (starting || running) return;
  starting = true;
  byId("actions").hidden = true;
  byId("loading").hidden = false;
  try {
    const [response] = await Promise.all([fetch("sizes.json"),loadEngine()]);
    if (!response.ok) throw new Error("Missing build manifest");
    const sizes = await response.json();
    const missing = Engine.getMissingFeatures({threads:false});
    if (missing.length) return fail("Use a WebGL 2 browser with graphics acceleration, or download the Windows build.");
    const config = {
      executable:"game",
      canvas,
      canvasResizePolicy:0,
      focusCanvas:true,
      fileSizes:sizes,
      persistentPaths:["/userfs"],
      args:touch?["--","--touch"]:[],
      onProgress:updateProgress,
      onExit:() => { if (running) location.reload(); }
    };
    if (touch) { canvas.width=960; canvas.height=540; }
    const engine = new Engine(config);
    await engine.startGame();
    if (!running) bootTimer=setTimeout(() => {
      if (!running) fail("The game could not start. Check graphics acceleration or try the Windows build.");
    },45000);
  } catch (error) {
    console.error(error);
    fail("Could not load the game. Check your connection and reload, or try the Windows build.");
  }
});
