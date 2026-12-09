#!/usr/bin/env node
// Browser check: a tab chosen the moment the app says a site is ready must stay
// chosen, and the hero must already show that site. For each site it opens
// ?site=<SITE>, clicks the Pulse tab in the same instant the app runs its ready
// routine (smtLoadDone(), called by the server's loadDone message), waits two
// seconds, and requires the tabs input and the open tab pane to still be Pulse.
// The load queues nav_select("tabs", "overview") for the end of its flush; if the
// app says ready before that flush lands, the queued switch undoes the click, and
// the hero has not drawn yet.
//
// Needs Playwright with Chromium (npm install -g playwright; npx playwright install chromium).
// Usage, against a running app:
//   NODE_PATH="$(npm root -g)" node scripts/check_tab_after_load.mjs [base-url] [SITE,SITE,...]
// Defaults: http://127.0.0.1:7436 and SRER,JORN,MOAB,HARV,KONZ. Exit 0 when every
// site keeps the tab with its hero in place at ready, 1 when any site switches the
// tab back or says ready before its hero shows the site, when a picker popup left
// open during a list load shows again on Change site, when a dialog opened from
// a dialog (About this site, then How this site was sampled) leaves the page
// unable to scroll or focus off the About link, or when the loading
// overlay's safety net (the last check, on Playwright's clock at 1440 and 390 px)
// lets an earlier load's lift close a later load's overlay or opens a load with
// an earlier load's 90 s note; 2 when the check could not run. Requests to
// neonscience.org are refused: the app boots from its bundles.
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
let chromium;
try {
  ({ chromium } = require("playwright"));
} catch (e) {
  console.error('Playwright is not installed: npm install -g playwright, then run with NODE_PATH="$(npm root -g)".');
  process.exit(2);
}

const base = (process.argv[2] || "http://127.0.0.1:7436").replace(/\/+$/, "");
const sites = (process.argv[3] || "SRER,JORN,MOAB,HARV,KONZ").split(",").map((s) => s.trim().toUpperCase()).filter(Boolean);
const TAB = "pulse";
const HOLD_MS = 2000;

let browser;
try {
  browser = await chromium.launch();
} catch (e) {
  console.error(`Chromium did not start: ${String(e.message).split("\n")[0]}`);
  process.exit(2);
}

let failed = 0;
let broken = 0;
for (const site of sites) {
  const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  let refused = 0;
  await ctx.route(/neonscience\.org/i, (r) => { refused++; r.abort(); });
  const page = await ctx.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
  // Click inside the page, right after the ready routine runs, so nothing
  // between "ready" and the click can let a queued update land first.
  await page.addInitScript((tab) => {
    window.__tabCheck = { readyAt: null, hero: null, clicked: false, noLink: false };
    document.addEventListener("DOMContentLoaded", () => {
      const done = window.smtLoadDone;
      if (typeof done !== "function") return;
      window.smtLoadDone = function () {
        const out = done.apply(this, arguments);
        const c = window.__tabCheck;
        if (c.readyAt === null) {
          c.readyAt = Math.round(performance.now());
          const hero = document.getElementById("heroStats");
          c.hero = hero ? (hero.textContent || "").replace(/\s+/g, " ").trim() : "";
          queueMicrotask(() => {
            const link = document.querySelector(`#tabs a[data-value="${tab}"]`);
            if (link) { link.click(); c.clicked = true; } else c.noLink = true;
          });
        }
        return out;
      };
    });
  }, TAB);
  try {
    await page.goto(`${base}/?site=${encodeURIComponent(site)}`, { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.waitForFunction(() => window.__tabCheck && (window.__tabCheck.clicked || window.__tabCheck.noLink), null, { timeout: 120000 });
    if (await page.evaluate(() => window.__tabCheck.noLink)) throw new Error(`no ${TAB} tab link at ready`);
    await page.waitForTimeout(HOLD_MS);
    const state = await page.evaluate(() => {
      // The open pane, named by the link that opens it. Every tab's link is in
      // the nav, a menu's items too; a menu's panes carry the menu's own
      // tabsetid, so each link is followed to its pane rather than matching ids.
      const nav = document.getElementById("tabs");
      const links = nav ? Array.from(nav.querySelectorAll('a[data-value][href^="#tab-"]')) : [];
      const open = links.filter((a) => {
        const pane = document.getElementById(a.getAttribute("href").slice(1));
        return pane && pane.classList.contains("active");
      }).map((a) => a.getAttribute("data-value"));
      return {
        readyAt: window.__tabCheck.readyAt,
        hero: window.__tabCheck.hero,
        input: window.Shiny && window.Shiny.shinyapp ? window.Shiny.shinyapp.$inputValues.tabs : null,
        pane: open.length ? open.join(" and ") : null,
      };
    });
    const heroOk = new RegExp(`\\b${site}\\b`).test(state.hero || "");
    const kept = state.input === TAB && state.pane === TAB;
    const ok = kept && heroOk;
    if (!ok) failed++;
    console.log(`${ok ? "ok  " : "FAIL"} ${site}: ready at ${state.readyAt} ms ${heroOk ? "with the hero showing the site" : "before the hero showed the site"}, clicked ${TAB}; ${HOLD_MS / 1000} s later the tabs input is ${state.input} and the open pane is ${state.pane}${kept ? "" : " (switched back)"}${errors.length ? `; console errors: ${errors.length}` : ""}${refused ? `; neonscience.org requests refused: ${refused}` : ""}`);
  } catch (e) {
    broken++;
    console.log(`ERR  ${site}: ${String(e.message).split("\n")[0]}`);
  }
  await ctx.close();
}

// A picker popup left open while a site loads from the list must not show again
// on "Change site": open the first site's popup, load the second site from the
// browse list, press Change site, and require no open popup once the picker is
// back (kickMaps closes it).
let popupFailed = 0;
if (sites.length > 1) {
  const [first, second] = sites;
  const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await ctx.route(/neonscience\.org/i, (r) => r.abort());
  const page = await ctx.newPage();
  const popupFor = (code) => page.evaluate((code) => {
    const w = window.HTMLWidgets && HTMLWidgets.find("#nationalPicker");
    const m = w && w.getMap && w.getMap();
    if (!m) return false;
    let hit = null;
    m.eachLayer((l) => {
      if (hit || !l.getPopup || !l.getPopup()) return;
      const c = String(l.getPopup().getContent());
      if (c.indexOf(code) >= 0 && /Explore/.test(c)) hit = l;
    });
    if (hit) hit.openPopup();
    return !!hit;
  }, code);
  const popupOpen = () => page.evaluate(() => {
    const m = HTMLWidgets.find("#nationalPicker").getMap();
    return !!(m._popup && m.hasLayer(m._popup)) || !!document.querySelector("#nationalPicker .leaflet-popup");
  });
  try {
    await page.goto(`${base}/`, { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.waitForFunction((code) => {
      try {
        let hit = false;
        HTMLWidgets.find("#nationalPicker").getMap().eachLayer((l) => { if (l.getPopup && l.getPopup() && String(l.getPopup().getContent()).indexOf(code) >= 0) hit = true; });
        return hit;
      } catch (e) { return false; }
    }, first, { timeout: 120000 });
    if (!(await popupFor(first))) throw new Error(`no picker popup for ${first}`);
    await page.locator(".site-browse summary").click();
    const card = page.locator(".site-card").filter({ has: page.locator(".sc-name b", { hasText: new RegExp(`^${second}$`) }) }).first();
    await card.scrollIntoViewIfNeeded();
    await card.click();
    await page.waitForFunction((code) => new RegExp(`\\b${code}\\b`).test((document.getElementById("heroStats") || {}).textContent || ""), second, { timeout: 120000 });
    await page.waitForTimeout(1500);
    await page.locator("#changeSite").first().click();
    await page.waitForFunction(() => { const el = document.getElementById("nationalPicker"); return !!el && el.clientWidth > 0; }, null, { timeout: 20000 });
    await page.waitForTimeout(1500);
    const open = await popupOpen();
    if (open) popupFailed++;
    console.log(`${open ? "FAIL" : "ok  "} popup: ${first}'s picker popup was open while ${second} loaded from the list; after Change site the picker shows ${open ? "that popup again" : "no popup"}`);
  } catch (e) {
    broken++;
    console.log(`ERR  popup: ${String(e.message).split("\n")[0]}`);
  }
  await ctx.close();
}

// A dialog opened from inside a dialog must leave the page scrolling and give
// focus back to the control that opened the first one. Shiny replaces the open
// dialog without closing it, so Bootstrap restores the locked page once the last
// one closes; www/dialog-focus.js puts the page's own scroll styles back. The
// app's one chain: About this site from the first site's picker popup, then How
// this site was sampled from inside it, then Escape, at 1440 and 390 px. The
// body's overflow and padding-right must be empty, an 800 px wheel from the top
// must move the page, and focus must be on the popup's About link.
let chainChecks = 0;
let chainFailed = 0;
for (const viewport of [{ width: 1440, height: 900 }, { width: 390, height: 844 }]) {
  const at = `${viewport.width} px`;
  const code = sites[0];
  const ctx = await browser.newContext({ viewport });
  await ctx.route(/neonscience\.org/i, (r) => r.abort());
  const page = await ctx.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
  const dialogTitle = (re) => page.waitForFunction((src) => {
    const t = document.querySelector(".modal.show .modal-title");
    return !!t && new RegExp(src).test(t.textContent || "") && document.querySelector(".modal.show").contains(document.activeElement);
  }, re, { timeout: 20000 });
  try {
    await page.goto(`${base}/`, { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.waitForFunction((code) => {
      try {
        let hit = null;
        HTMLWidgets.find("#nationalPicker").getMap().eachLayer((l) => {
          if (!hit && l.getPopup && l.getPopup() && String(l.getPopup().getContent()).indexOf(code) >= 0) hit = l;
        });
        if (hit) hit.openPopup();
        return !!hit && !!document.querySelector("#nationalPicker .leaflet-popup-content a");
      } catch (e) { return false; }
    }, code, { timeout: 120000 });
    await page.waitForTimeout(800);
    await page.locator("#nationalPicker .leaflet-popup-content a", { hasText: "About this site" }).first().focus();
    await page.keyboard.press("Enter");
    await dialogTitle(`^${code} `);
    await page.locator(".modal.show button.how-sampled").first().focus();
    await page.keyboard.press("Enter");
    await dialogTitle(`How ${code} was sampled`);
    await page.keyboard.press("Escape");
    await page.waitForFunction(() => !document.querySelector(".modal.show, .modal-backdrop"), null, { timeout: 20000 });
    await page.waitForTimeout(400);
    const s = await page.evaluate(() => {
      const a = document.activeElement;
      return {
        overflow: document.body.style.overflow, pad: document.body.style.paddingRight,
        onLink: !!a && !!a.closest(".leaflet-popup") && /About this site/.test(a.textContent || ""),
        active: !a || a === document.body ? "BODY" : `${a.tagName} "${(a.textContent || "").replace(/\s+/g, " ").trim().slice(0, 30)}"`,
      };
    });
    await page.evaluate(() => window.scrollTo(0, 0));
    await page.mouse.move(viewport.width / 2, 20);    // over the top bar, not the map
    await page.mouse.wheel(0, 800);
    await page.waitForTimeout(600);
    const moved = await page.evaluate(() => Math.round(window.scrollY));
    const ok = s.overflow === "" && s.pad === "" && moved > 0 && s.onLink;
    chainChecks++;
    if (!ok) chainFailed++;
    console.log(`${ok ? "ok  " : "FAIL"} dialog chain at ${at}: About this site, then How ${code} was sampled, then Escape: body overflow "${s.overflow}", ` +
      `padding-right "${s.pad}"; an 800 px wheel moved the page ${moved} px; focus on ${s.onLink ? "the About link" : s.active}`);
  } catch (e) {
    broken++;
    console.log(`ERR  dialog chain at ${at}: ${String(e.message).split("\n")[0]}`);
  }
  if (errors.length) console.log(`     ${errors.length} console error${errors.length === 1 ? "" : "s"} in the dialog-chain page at ${at}; first: ${errors[0].slice(0, 160)}`);
  await ctx.close();
}

// The overlay's safety net, on the page's own clock, at 1440 and 390 px (as in
// Small Mammal's check): smtLoadStart() with no load behind it keeps the overlay
// up at 89 s and 91 s (with the 90 s note) and lifts it by 96 s. A second start
// 92 s into a first one, right after a loadDone or with none between, must open
// with the page's own note and still be up 10 s later, so an earlier load's 5 s
// lift cannot close a later load's overlay.
const PAGE_NOTE = "Loading the charts and maps";                 // the note ui.R builds the overlay with
const LATE_NOTE = "This site is taking longer than usual.";      // the note the 90 s step writes
let netChecks = 0;
let netFailed = 0;
for (const viewport of [{ width: 1440, height: 900 }, { width: 390, height: 844 }]) {
  const at = `${viewport.width} px`;
  const ctx = await browser.newContext({ viewport });
  await ctx.route(/neonscience\.org/i, (r) => r.abort());
  const page = await ctx.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
  const overlay = () => page.evaluate(() => {
    const ov = document.getElementById("loadOverlay");
    const note = document.querySelector(".load-note");
    return { up: !!ov && getComputedStyle(ov).display !== "none", note: note ? note.textContent.trim() : "" };
  });
  const expect = (label, s, up, noteStart) => {
    const ok = s.up === up && (!up || !noteStart || s.note.startsWith(noteStart));
    netChecks++;
    if (!ok) netFailed++;
    console.log(`${ok ? "ok  " : "FAIL"} safety net at ${at}, ${label}: the overlay is ${s.up ? `up, note "${s.note.slice(0, 48)}"` : "down"}` +
      `${ok ? "" : ` (expected ${up ? `up${noteStart ? ` with "${noteStart}..."` : ""}` : "down"})`}`);
  };
  const idle = () => page.waitForFunction(() => !document.documentElement.classList.contains("shiny-busy"), null, { timeout: 60000 });
  try {
    await page.clock.install();
    await page.goto(`${base}/`, { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.waitForFunction(() => window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected(), null, { timeout: 120000 });
    await idle(); await page.waitForTimeout(1500); await idle();
    await page.evaluate(() => smtLoadStart("safety net check"));
    await page.clock.runFor(89000);
    expect("89 s after a start that never hears loadDone", await overlay(), true, PAGE_NOTE);
    await page.clock.runFor(2000);
    expect("91 s", await overlay(), true, LATE_NOTE);
    await page.clock.runFor(5000);
    expect("96 s", await overlay(), false, "");
    await page.evaluate(() => smtLoadStart("first"));
    await page.clock.runFor(92000);
    expect("92 s into a first start", await overlay(), true, LATE_NOTE);
    await page.evaluate(() => { smtLoadDone(); smtLoadStart("second"); });
    expect("a start right after a loadDone at 92 s", await overlay(), true, PAGE_NOTE);
    await page.clock.runFor(10000);
    expect("that start 10 s later", await overlay(), true, PAGE_NOTE);
    await page.evaluate(() => smtLoadDone());
    await page.evaluate(() => smtLoadStart("third"));
    await page.clock.runFor(92000);
    await page.evaluate(() => smtLoadStart("fourth"));
    expect("a second start 92 s into a first, no loadDone between", await overlay(), true, PAGE_NOTE);
    await page.clock.runFor(10000);
    expect("that start 10 s later", await overlay(), true, PAGE_NOTE);
    await page.evaluate(() => smtLoadDone());
  } catch (e) {
    broken++;
    console.log(`ERR  safety net at ${at}: ${String(e.message).split("\n")[0]}`);
  }
  if (errors.length) console.log(`     ${errors.length} console error${errors.length === 1 ? "" : "s"} in the safety-net page at ${at}; first: ${errors[0].slice(0, 160)}`);
  await ctx.close();
}
await browser.close();
if (broken) {
  console.log(`${broken} check(s) could not run.`);
  process.exit(2);
}
console.log(failed ? `${failed} of ${sites.length} sites switched the chosen tab back or said ready before the hero.` : `All ${sites.length} sites kept the chosen tab, with the hero in place at ready.`);
if (popupFailed) console.log("A picker popup left open during a list load showed again on Change site.");
console.log(chainFailed ? `${chainFailed} of ${chainChecks} dialog-chain checks failed.` : `All ${chainChecks} dialog-chain checks passed.`);
console.log(netFailed ? `${netFailed} of ${netChecks} safety-net checks failed.` : `All ${netChecks} safety-net checks passed.`);
process.exit(failed || popupFailed || chainFailed || netFailed ? 1 : 0);
