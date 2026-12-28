// Sizes are in GB. Only leaves can enter the selection.
const sample = [
  [
    ["Diskard build", 7, 32],
    ["Weather build", 5, 88],
    ["npm cache", 14, 25],
    ["Homebrew cache", 10, 60],
    ["Source repositories", 88, 1, "Protected"],
  ],
  [
    ["Studio suite", 58, 3, "Managed"],
    ["Office suite", 18, 8, "Managed"],
    ["Other app bundles", 16, 1, "Managed"],
  ],
  [
    ["Docker.dmg", 2.1, 71, "Installer"],
    ["AndroidStudio.dmg", 1.8, 45, "Installer"],
    ["Xcode.dmg", 10.1, 92, "Installer"],
    ["Assets.zip", 8, 57, "Personal"],
    ["Vacation.zip", 4, 122, "Personal"],
    ["Interview.mov", 10, 5, "Personal"],
    ["Portfolio.pdf", 12, 21, "Personal"],
    ["Keynote.key", 8, 13, "Personal"],
    ["Research.pages", 12, 4, "Personal"],
  ],
  [
    ["Photos Library", 40, 1, "Managed"],
    ["Launch.mov", 8, 14, "Personal"],
    ["Trip.mp4", 4, 11, "Personal"],
  ],
  [
    ["Llama", 18, 35, "Managed"],
    ["Qwen", 12, 4, "Managed"],
    ["Whisper", 14, 45, "Managed"],
  ],
  [
    ["Chrome cache", 3, 4],
    ["Slack cache", 2, 11],
    ["Spotify cache", 1, 6],
    ["iPhone backup", 10, 43, "Managed"],
    ["Diagnostic.log", 2, 72, "Log"],
    ["Install.log", 2, 63, "Log"],
    ["Local snapshots", 4, 1, "Managed"],
    ["macOS files", 8, 1, "Protected"],
  ],
];
const folders = [
  [
    "Xcode build files",
    "Xcode build files",
    "Package caches",
    "Package caches",
    "Projects",
  ],
  ["Creative tools", "Productivity", "Other apps"],
  [
    "Downloads/Installers",
    "Downloads/Installers",
    "Downloads/Installers",
    "Downloads/Archives",
    "Downloads/Archives",
    "Downloads/Movies",
    "Local documents/PDFs",
    "Local documents/Presentations",
    "Local documents/Other",
  ],
  ["Photo library", "Movies", "Movies"],
  ["Ollama", "Ollama", "Hugging Face"],
  [
    "App caches",
    "App caches",
    "App caches",
    "Device backups",
    "Logs",
    "Logs",
    "Snapshots",
    "System",
  ],
];
const advice = {
  Cache:
    "Can be rebuilt. The next launch or build may be slower and require downloads.",
  Personal: "May be your only copy. Check your backup before removing it.",
  Installer:
    "Removing this installer leaves the installed app intact. Reinstallation may require a download.",
  Log: "Removing this log discards diagnostic history.",
  Managed: "Use the owning app or macOS to manage this item.",
  Protected:
    "Inspection only. Diskard keeps source and system files out of cleanup.",
};
const files = sample.flatMap((group, c) =>
  group.map(([name, size, age, type = "Cache"], i) => ({
    name,
    size,
    age,
    type,
    c,
    path: data[c][0] + "/" + folders[c][i],
    locked: ["Managed", "Protected"].includes(type),
  })),
);
const selected = new Set(),
  trash = new Set(),
  ignored = new Set(),
  openFolders = new Set();
const sum = (list) =>
  [...list].reduce((s, f) => s + Math.round(f.size * 10), 0) / 10;
let page = "home",
  query = "",
  filter = "",
  sort = "Size";
const categories = data.map((d) => d[0]);
const available = () => files.filter((f) => !trash.has(f));
const suggested = () =>
  available().filter((f) => f.type === "Cache" && !ignored.has(f));
const badge = (i) =>
  `<i class="icon" style="--c:${data[i][2]}">${icon(data[i][3])}</i>`;
const link = (key, text) =>
  `<button data-page="${key}" class="${page === key ? "active" : ""}">${text}</button>`;
function home() {
  const temp = document.createElement("div");
  temp.innerHTML = visual();
  const wheel = temp.querySelector(".wheel").outerHTML;
  temp.innerHTML = analytical();
  const graph = temp.children[1].outerHTML;
  return `<div class="hero">${wheel}<div><small>Macintosh HD</small><h1>412 GB used <small>of 512 GB</small></h1><p>80% full · 100 GB available</p></div></div>
<div class="review"><div><b>${sum(suggested())} GB to review</b><small>Build files and caches that can be recreated</small></div>${link("Suggested", "Explore suggestions " + icon("next", 14))}</div>
<div class="split"><div><h3>Storage by category</h3>${data.map(([name, size, color], i) => `<button class="row" data-i="${i}">${badge(i)}<span>${name}</span><small style="color:var(--blue)">+${data[i][6][period]} GB</small><b>${size} GB</b>${icon("next", 14)}</button>`).join("")}</div><div><h3>Storage growth</h3>${graph}<p>Developer files grew the most, up ${data[0][6][period]} GB.</p></div></div>`;
}
function leaf(f) {
  const id = files.indexOf(f);
  return `<div class="item">${f.locked ? '<span class="lock" title="Inspection only">' + icon("M5 10h14v11H5zM8 10V6a4 4 0 0 1 8 0v4", 16) + "</span>" : `<input type="checkbox" aria-label="Select ${f.name}" data-check="${id}" ${selected.has(f) ? "checked" : ""}>`}<button data-file="${id}"><span>${f.name}<small>${f.type} · ${f.age} days old${ignored.has(f) ? " · Ignored" : ""}</small></span><b>${f.size} GB</b>${icon("next", 14)}</button></div>`;
}
function tree(list, path) {
  const groups = new Map();
  for (const f of list) {
    const name = f.path.slice(path.length + 1).split("/")[0];
    if (!groups.has(name)) groups.set(name, []);
    groups.get(name).push(f);
  }
  const byName = (a, b) => a.name.localeCompare(b.name);
  const order = (a, b) =>
    sort === "Name"
      ? byName(a, b)
      : sort === "Age"
        ? b.age - a.age
        : b.size - a.size;
  return [...groups]
    .map(([name, items]) => {
      if (!name) return items.sort(order).map(leaf).join("");
      const key = path + "/" + name;
      return `<details data-key="${key}" ${query || filter || openFolders.has(key) ? "open" : ""}><summary><span>${icon("M3 5h7l2 3h9v12H3z")} ${name}</span><small>${items.length} ${items.length === 1 ? "item" : "items"}</small><b>${sum(items)} GB</b></summary><div>${tree(items, key)}</div></details>`;
    })
    .join("");
}
function results() {
  const list = (
    page === "Suggested"
      ? suggested()
      : available().filter((f) => categories[f.c] === page)
  ).filter(
    (f) =>
      (!filter || filter === f.type) &&
      (f.path + "/" + f.name).toLowerCase().includes(query.toLowerCase()),
  );
  $("#results").innerHTML =
    `<p>${list.length} items · ${sum(list)} GB shown</p>` +
    (page === "Suggested" ? list.map(leaf).join("") : tree(list, page));
  if (!list.length) $("#results").innerHTML += "<p>No matching items.</p>";
}
function detail() {
  return `<h1>${page}</h1><p>${page === "Suggested" ? "These files can be rebuilt. Select only the ones you want to remove." : "Expand a folder and click an item for details. Locked items are for inspection only."}</p>
<div class="tools"><input type="search" placeholder="Search files and folders" aria-label="Search files and folders"><select id="type" aria-label="Type"><option value="">All types</option>${Object.keys(
    advice,
  )
    .map((t) => "<option>" + t + "</option>")
    .join(
      "",
    )}</select><select id="sort" aria-label="Sort files within folders">${["Size", "Age", "Name"].map((s) => `<option value="${s}">Sort by ${s}</option>`).join("")}</select><button id="expand">Expand all</button></div><div id="results"></div>`;
}
function tray() {
  $("#tray").innerHTML = selected.size
    ? `<b>${selected.size} selected · ${sum(selected)} GB</b><button id="clear">Clear</button><button class="primary" id="review">Review cleanup</button>`
    : "";
}
function renderApp() {
  $("#app").innerHTML =
    `<aside>${link("home", icon("M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z") + "Overview")}${link("Suggested", icon("M4 12l5 5L20 6") + "Suggested")}<h3>Categories</h3>${categories.map((n, i) => link(n, badge(i) + n)).join("")}</aside>
<div class="panel"><div class="flex crumb">${link("home", "Macintosh HD")}${icon("next", 14)}${page === "home" ? "Overview" : page}<small>Dec 15 scan</small></div>
${trash.size ? `<div class="review">${sum(trash)} GB in simulated Trash · Scan totals unchanged<button id="undo">Restore all</button></div>` : ""}
${page === "home" ? home() : detail()}<div id="tray" aria-live="polite"></div></div>`;
  if (page !== "home") {
    $("input[type=search]").value = query;
    $("#type").value = filter;
    $("#sort").value = sort;
    if (page === "Suggested") $("#expand").remove();
    results();
  }
  tray();
}
function modal(title, html) {
  dialog.innerHTML =
    `<div class="flex"><h2>${title}</h2><button aria-label="Close" onclick="dialog.close()">${icon("close")}</button></div>` +
    html;
  if (!dialog.open) dialog.showModal();
}
function inspect(f) {
  modal(
    f.name,
    `<p>${f.path.replaceAll("/", " / ")}</p><p>${f.size} GB · ${f.type} · ${f.age} days old</p><p>${advice[f.type]}</p>${f.locked ? "" : `<button class="primary" id="toggle">${selected.has(f) ? "Remove from selection" : "Add to selection"}</button>`}${f.type === "Cache" ? '<button id="ignore">' + (ignored.has(f) ? "Show in suggestions" : "Hide from suggestions") + "</button>" : ""}`,
  );
  if ($("#toggle"))
    $("#toggle").onclick = () => {
      selected.has(f) ? selected.delete(f) : selected.add(f);
      dialog.close();
      results();
      tray();
    };
  if ($("#ignore"))
    $("#ignore").onclick = () => {
      ignored.has(f) ? ignored.delete(f) : ignored.add(f);
      dialog.close();
      results();
    };
}
function reviewSelection() {
  if (!selected.size) {
    dialog.close();
    return;
  }
  modal(
    "Review cleanup",
    [...selected]
      .map(
        (f) =>
          `<div class="entry"><small>${f.path}</small><div class="flex"><b>${f.name} · ${f.size} GB</b><button data-remove="${files.indexOf(f)}" aria-label="Remove ${f.name}">${icon("close")}</button></div><small>${advice[f.type]}</small></div>`,
      )
      .join("") +
      `<p>This simulation changes no files. Moving files to Trash does not immediately free space.</p><button class="primary" id="confirm">Simulate moving ${sum(selected)} GB to Trash</button>`,
  );
}
document.addEventListener(
  "toggle",
  (e) => {
    if (
      e.target.matches("details") &&
      e.target.isConnected &&
      !filter &&
      !query
    )
      openFolders[e.target.open ? "add" : "delete"](e.target.dataset.key);
  },
  true,
);
document.oninput = (e) => {
  if (e.target.type === "search") {
    query = e.target.value;
    results();
  }
};
document.onchange = (e) => {
  const t = e.target;
  if (t.matches("input[data-check]")) {
    selected[t.checked ? "add" : "delete"](files[t.dataset.check]);
    tray();
  } else if (t.id === "type") {
    filter = t.value;
    results();
  } else if (t.id === "sort") {
    sort = t.value;
    results();
  } else if (t.matches("select")) {
    period = t.selectedIndex;
    renderApp();
  }
};
document.addEventListener("click", (e) => {
  const b = e.target.closest("button,[data-i]");
  if (!b) return;
  const { page: dest, i, file, remove } = b.dataset;
  if (dest || i !== undefined) {
    page = dest || categories[i];
    query = filter = "";
    sort = "Size";
    renderApp();
    window.scrollTo(0, 0);
  }
  if (file !== undefined) inspect(files[file]);
  if (remove !== undefined) {
    selected.delete(files[remove]);
    renderApp();
    reviewSelection();
  }
  if (b.id === "expand") {
    const all = [...document.querySelectorAll("details")];
    const expand = all.some((d) => !d.open);
    all.forEach((d) => (d.open = expand));
    b.textContent = expand ? "Collapse all" : "Expand all";
  }
  if (b.id === "clear") {
    selected.clear();
    renderApp();
  }
  if (b.id === "review") reviewSelection();
  if (b.id === "confirm") {
    const amount = sum(selected);
    selected.forEach((f) => trash.add(f));
    selected.clear();
    renderApp();
    modal(
      "Moved to simulated Trash",
      `<p>${amount} GB moved. Available space remains 100 GB. You can restore all items from the scan banner.</p><button class="primary" onclick="dialog.close()">Done</button>`,
    );
  }
  if (b.id === "undo") {
    trash.clear();
    renderApp();
  }
});
if (location.search === "?demo") renderApp();
