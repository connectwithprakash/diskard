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
