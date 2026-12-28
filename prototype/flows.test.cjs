const { test, before, after } = require("node:test");
const assert = require("node:assert/strict");
const { chromium } = require("playwright");
const { pathToFileURL } = require("node:url");
let browser;
before(async () => {
  browser = await chromium.launch();
});
after(async () => {
  await browser?.close();
});
function scenario(id, run) {
  test(id, async () => {
    const p = await browser.newPage();
    try {
      p.setDefaultTimeout(2500);
      const errors = [];
      p.on("pageerror", (e) => errors.push(e.message));
      await p.goto(
        pathToFileURL(__dirname + "/index.html").href +
          (id.startsWith("S") ? "?demo" : ""),
      );
      const click = (s) => p.locator(s).first().click();
      const nav = (name) => click('aside [data-page="' + name + '"]');
      const has = async (s, re) =>
        assert.match(await p.locator(s).first().innerText(), re);
      const select = (name) =>
        p.getByLabel("Select " + name, { exact: true }).check();
      await run({ p, click, nav, has, select });
      assert.deepEqual(errors, []);
    } finally {
      await p.close();
    }
  });
}
scenario("S1 usage and chart navigation", async ({ p, click, has }) => {
  await has(".hero", /412 GB used/);
  await has(".hero", /100 GB available/);
  await has(".split", /\+40 GB/);
  await p.selectOption("select", { index: 0 });
  await has(".split", /\+16 GB/);
  await p.locator('.wheel [data-i="2"]').first().dispatchEvent("click");
  await has("#results", /68 GB/);
});
scenario("S2 inspection and filters", async ({ p, nav, click, has }) => {
  await nav("Documents");
  await click('summary:has-text("Downloads")');
  await click('summary:has-text("Installers")');
  await click('button:has-text("Docker.dmg")');
  await has("dialog", /2.1 GB.*71 days/s);
  await has("dialog", /installed app intact/);
  await p.keyboard.press("Escape");
  await p.fill("input[type=search]", "missing");
  await has("#results", /No matching/);
  await p.fill("input[type=search]", "");
  await p.selectOption("#type", "Installer");
  await p.selectOption("#sort", "Age");
  await has("#results", /3 items.*14 GB/s);
  await has(".item", /Xcode.dmg/);
  assert.equal(await p.locator("summary input").count(), 0);
});
scenario("S3 inspection only", async ({ p, nav, click, has }) => {
  await nav("System Data");
  await click("#expand");
  await has("summary", /6 GB/);
  for (const name of ["macOS files", "iPhone backup"]) {
    await click('button:has-text("' + name + '")');
    assert.equal(await p.locator("#toggle").count(), 0);
    await p.keyboard.press("Escape");
  }
  assert.equal(await p.getByRole("checkbox").count(), 5);
});
scenario(
  "S4 S5 cross-category review and restore",
  async ({ p, nav, click, select, has }) => {
    await nav("Documents");
    await click("#expand");
    await select("Docker.dmg");
    await nav("System Data");
    await click("#expand");
    await select("Slack cache");
    await click("#review");
    await has("dialog", /Docker.dmg.*Slack cache.*4.1 GB/s);
    await p.keyboard.press("Escape");
    await has("#tray", /2 selected/);
    await click("#review");
    await click("[data-remove]");
    await has("#confirm", /2 GB/);
    await click("#confirm");
    await has("dialog", /100 GB/);
    await p.keyboard.press("Escape");
    assert.equal(await p.getByLabel("Select Slack cache").count(), 0);
    await nav("Documents");
    assert.equal(await p.getByLabel("Select Docker.dmg").count(), 1);
    await click("#undo");
    await nav("System Data");
    await select("Slack cache");
    await click("#clear");
    assert.equal(await p.locator("#review").count(), 0);
  },
);
scenario("S6 hide and restore suggestion", async ({ nav, click, has, p }) => {
  await has(".review", /42 GB/);
  await nav("Suggested");
  await click('button:has-text("npm cache")');
  await click("#ignore");
  await has("#results", /28 GB/);
  await nav("Developer");
  await click("#expand");
  await click('button:has-text("npm cache")');
  await click("#ignore");
  await nav("Suggested");
  await has("#results", /42 GB/);
  assert.equal(await p.locator(":checked[type=checkbox]").count(), 0);
});
scenario(
  "B01 B02 B03 choose, remove, stop and retry",
  async ({ click, has, p }) => {
    await click("#choose");
    await click("#cancel");
    await has("#app", /Choose folders/);
    await click("#choose");
    await click("#loc0");
    await click("#loc2");
    await click("#loc0");
    await click("#start");
    await click("#stop");
    await has("#app", /Stopped/);
    await click("#retry");
    await p.waitForSelector("#rescan", { timeout: 7000 });
    await has("#summary", /68 GB/);
    assert.equal(await p.locator('[data-cat="0"]').count(), 0);
  },
);
scenario(
  "B04 B05 B06 B07 partial access, retry, inspect and stale results",
  async ({ p, click, has }) => {
    await click("#choose");
    await click("#loc0");
    await click("#loc2");
    await click("#deny2");
    await click("#start");
    await p.waitForSelector("#rescan", { timeout: 7000 });
    await has("#app", /Partial scan/);
    await has("#app", /Unknown/);
    await has("#summary", /124 GB/);
    await click("#grant2");
    await p.waitForSelector("#rescan", { timeout: 7000 });
    await has("#summary", /192 GB/);
    await click('button[data-cat="2"]');
    let details = await p.locator("dialog").innerText();
    await p.keyboard.press("Escape");
    await p.locator('circle[data-cat="2"]').dispatchEvent("click");
    await has("dialog", /68 GB/);
    assert.equal(await p.locator("dialog").innerText(), details);
    await p.keyboard.press("Escape");
    const stamp = await p.locator("time").innerText();
    await click("#fail");
    await p.waitForSelector("#rescan", { timeout: 7000 });
    await has("#app", /Refresh failed/);
    assert.equal(await p.locator("time").innerText(), stamp);
  },
);

const compare = (p) => p.goto(pathToFileURL(__dirname + "/beta10.html").href);
scenario("DS01 linked views and responsive layouts", async ({ p, click }) => {
  await compare(p);
  for (const width of [1440, 1280, 1101, 940, 850, 760, 390]) {
    await p.setViewportSize({
      width,
      height: width === 760 ? 520 : width === 940 ? 640 : 850,
    });
    for (let i = 0; i < 5; i++) {
      await click("nav [data-do=screen" + i + "]");
      const clipped = await p
        .locator(".body,.row,.foot,.window")
        .evaluateAll((nodes) =>
          nodes
            .filter((n) => n.scrollWidth > n.clientWidth + 2)
            .map((n) => n.className),
        );
      assert.deepEqual(clipped, [], width + " screen " + i + " " + clipped);
    }
    await click("[data-do=theme]");
  }
  await click("[data-do=soloA]");
  assert.equal(await p.locator("section").count(), 1);
  await click("[data-do=all]");
  assert.equal(await p.locator("section").count(), 3);
});
scenario(
  "DS02 inspect apps without selecting, preserve filters",
  async ({ p, click, has }) => {
    await compare(p);
    await has("#A", /6 applications · 14 GB/);
    await p.locator("#A input").pressSequentially("studio");
    assert.equal(await p.locator("#C input").inputValue(), "studio");
    await p.locator("#B .row").first().press("Enter");
    await has("#C .details", /Studio.app/);
    assert.equal(await p.locator("input[type=checkbox]").count(), 0);
    await click("nav [data-do=screen0]");
    await click("#B [data-do=screen1]");
    await has("#A .details", /Inspection only/);
    await p.locator("#C input").fill("none");
    await has("#B", /No matching applications/);
    await click("#B [data-do=clear]");
    await click("#A [data-do=sortmb]");
    await has("#C .row", /Paper/);
    await p.locator("#B select").selectOption("2000");
    assert.equal(await p.locator("#A .row").count(), 2);
  },
);
scenario(
  "DS03 protected copy, hidden selection, cancellation and restore",
  async ({ p, click, has }) => {
    await compare(p);
    await click("nav [data-do=screen3]");
    assert.equal(await p.locator("#A input[type=checkbox]").count(), 2);
    await click("#A [data-id=f1]");
    await click("nav [data-do=screen2]");
    await p.locator("#B input[type=search]").fill("winter");
    await has("#C .foot", /1 outside/);
    await click("#B [data-id=f3]");
    await click("#C .foot button");
    await has("#A .body", /Documents\/Travel\/Field guide.pdf/);
    await has("#B .keep", /Downloads/);
    await click("#C [data-do=cancel]");
    await has("#A .foot", /2 selected/);
    await click("#A .foot button");
    await click("#A [data-do=move]");
    await has("#C .body", /No space was freed/);
    await click("#B [data-do=restore]");
    await has("#B .body", /Winter portfolio/);
  },
);

scenario(
  "DS03 moving to Demo Trash preserves used space",
  async ({ p, click, has }) => {
    await compare(p);
    await click("nav [data-do=screen0]");
    const free = await p.locator("#A .amount").innerText();
    await click("#C .treemap [data-do=screen2]");
    await click("#C [data-id=f1]");
    await click("#C .foot button");
    await p.keyboard.press("Escape");
    assert.equal(
      await p
        .locator("#C .foot button")
        .evaluate((b) => document.activeElement === b),
      true,
    );
    await click("#C .foot button");
    await click("#C [data-do=move]");
    await click("nav [data-do=screen0]");
    await has("#A .body", /Demo Trash/);
    assert.equal(await p.locator("#C .amount").innerText(), free);
  },
);

test("HT01 to HT03 | History comparisons share a timeline and preserve gaps", async () => {
  const page = await browser.newPage({
    viewport: { width: 1440, height: 960 },
  });
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.setDefaultTimeout(2500);
  try {
    await page.goto(pathToFileURL(__dirname + "/history.html").href);
    const plot = page.locator(".plot").first();
    const readings = () => page.locator(".readout span").allTextContents();
    assert.equal(await page.locator("article").count(), 3);
    assert.equal(await plot.locator('path[fill="url(#fill)"]').count(), 2);
    assert.match((await readings())[0], /330.32 GB.*17.92 GB/);
    const bounds = await plot.boundingBox();
    await page.mouse.move(bounds.x + 44, bounds.y + 50);
    assert.ok((await readings()).every((v) => v.startsWith("Nov 1 ")));
    await page.mouse.click(bounds.x + 44, bounds.y + 50);
    await page.mouse.move(0, 0);
    assert.match((await readings())[2], /Baseline/);
    await plot.focus();
    for (let n = 0; n < 14; n++) await page.keyboard.press("ArrowRight");
    assert.match((await readings())[2], /Nov 14 to 17/);
    await page.locator("[data-event]").first().click();
    assert.equal(await page.locator("dialog .row").count(), 6);
    await page.keyboard.press("Escape");
    await page.locator("[data-cat]").first().click();
    assert.equal(await page.locator("dialog .row").count(), 28);
    await page.keyboard.press("Escape");
    assert.match((await readings())[0], /Nov 17/);
    await page.click('[data-days="7"]');
    assert.ok(
      (await page.locator(".foot").allTextContents()).every((v) =>
        v.includes("7 scans"),
      ),
    );
    await page.click("#theme");
    await page.click('nav [data-mode="1"]');
    assert.equal(await page.locator(".dark article").count(), 1);
    await page.click('[aria-label="Compare all"]');
    await page.selectOption("#fixture", "2");
    assert.equal(await page.locator("[data-event]").count(), 1);
    assert.match((await readings())[2], /Nov 24 to 30/);
    await page.selectOption("#fixture", "1");
    assert.equal(await page.locator("[data-event]").count(), 0);
    assert.match(await page.locator(".empty").innerText(), /second scan/);
    await page.selectOption("#fixture", "all");
    for (const width of [1101, 760, 375, 320]) {
      await page.setViewportSize({ width, height: 640 });
      assert.ok(
        await page.evaluate(
          () =>
            document.documentElement.scrollWidth <= innerWidth &&
            Array.from(document.querySelectorAll(".row")).every(
              (r) => r.scrollWidth <= r.clientWidth,
            ),
        ),
      );
    }
    assert.deepEqual(errors, []);
  } finally {
    await page.close();
  }
});
