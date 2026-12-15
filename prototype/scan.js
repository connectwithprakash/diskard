if (location.search !== "?demo") {
  const root = $("#app");
  root.className = "scan";
  const paths = [
    "~/Developer",
    "/Applications",
    "~/Documents",
    "~/Pictures",
    "~/Models",
    "~/Library",
  ];
  let scope = [],
    draft = [],
    blocked = new Set(),
    saved = null,
    timer;
  const button = (id, label, primary = false) =>
    `<button id="${id}" class="${primary ? "primary" : ""}">${label}</button>`;
  function screen(html) {
    root.innerHTML = html;
    const h = root.querySelector("h1");
    h.tabIndex = -1;
    h.focus({ preventScroll: true });
  }
  function welcome() {
    screen(`<div class="intro"><div class="art">${icon("M3 5h7l2 3h9v12H3z", 60)}</div><h1>Where’s my space going?</h1>
 <p>Choose the folders you want Diskard to inspect. See what takes up space before deciding what to keep.</p>
 <div class="facts">${[
   [
     "M5 10h14v11H5zM8 10V6a4 4 0 0 1 8 0v4",
     "Your data stays on your Mac",
     "Diskard uses file names and sizes to group items locally.",
   ],
   [
     "M3 12l6 6L21 6",
     "Read-only scan",
     "Scanning won’t move or delete anything. You can stop at any time.",
   ],
 ]
   .map(
     ([i, t, d]) =>
       `<div>${icon(i, 22)}<div><b>${t}</b><p>${d}</p></div></div>`,
   )
   .join("")}</div>
 ${button("choose", "Choose folders", true)}<small>This prototype uses sample folders. No Mac permissions required.</small></div>`);
  }
  function chooser() {
    screen(`<h1>Choose folders</h1><p>Include only what you want to scan. Use the access controls to simulate a permission change.</p>
 <div class="locations">${paths.map((path, i) => `<div class="flex"><label><input type="checkbox" id="loc${i}" ${draft.includes(i) ? "checked" : ""}>${badge(i)}<span>${path}</span></label><button id="deny${i}" ${draft.includes(i) ? "" : "disabled"}>${blocked.has(i) ? "Allow access" : "Deny access"}</button></div>`).join("")}</div>
 <div class="actions">${button("cancel", "Cancel")}${button("start", "Start scan", true)}</div>`);
    updateStart();
  }
  function updateStart() {
    $("#start").disabled = !draft.length;
    $("#start").textContent = draft.length
      ? "Scan " + draft.length + (draft.length === 1 ? " folder" : " folders")
      : "Start scan";
  }
  root.addEventListener("change", (e) => {
    if (!e.target.id.startsWith("loc")) return;
    const i = Number(e.target.id.slice(3));
    draft = e.target.checked ? [...draft, i] : draft.filter((v) => v !== i);
    $("#deny" + i).disabled = !e.target.checked;
    updateStart();
  });
  function scan(fail = false) {
    clearInterval(timer);
    screen(
      `<div class="intro"><div class="art">${icon("M3 5h7l2 3h9v12H3z", 60)}</div><h1>Scanning folders</h1><p>${scope.map((i) => paths[i]).join(" · ")}</p><progress aria-label="Scan progress" max="30" value="0"></progress><p id="step" role="status">Preparing scan</p>${button("stop", "Stop scan")}</div>`,
    );
    let tick = 0;
    timer = setInterval(() => {
      tick++;
      $("progress").value = tick;
      const i = scope[Math.floor(((tick - 1) * scope.length) / 30)];
      $("#step").textContent =
        (blocked.has(i) ? "Access denied for " : "Inspecting ") + paths[i];
      if (tick < 30) return;
      clearInterval(timer);
      if (fail) {
        overview("Refresh failed. Showing the previous scan.");
        return;
      }
      saved = {
        time: new Date().toLocaleTimeString(),
        read: scope.filter((i) => !blocked.has(i)),
        missing: scope.filter((i) => blocked.has(i)),
      };
      overview();
    }, 90);
  }
  function overview(warning = "") {
    const { read, missing, time } = saved;
    const total = sum(files.filter((f) => read.includes(f.c)));
    let offset = 0;
    const arcs = read
      .map((i) => {
        const size = data[i][1];
        const result = `<circle data-cat="${i}" cx="100" cy="100" r="84" fill="none" stroke="${data[i][2]}" stroke-width="25" pathLength="${total}" stroke-dasharray="${size - total / 300} ${total}" stroke-dashoffset="${-offset}"><title>${categories[i]} · ${size} GB</title></circle>`;
        offset += size;
        return result;
      })
      .join("");
    screen(`<div class="flex"><h1>Overview</h1>${button("rescan", "Rescan", true)}</div>
 <p>Macintosh HD · 412 GB used of 512 GB · 100 GB available</p>
 ${warning ? `<div class="review" role="alert">${warning}</div>` : ""}
 <div id="summary"><div class="wheel"><svg viewBox="0 0 200 200">${arcs}</svg><div><b class="big">${read.length ? total + " GB" : "Unknown"}</b><p>Scanned</p></div></div>
 <div><h2>${missing.length ? "Partial scan" : "Scan complete"}</h2><p>${read.length} of ${scope.length} folders inspected at <time>${time}</time></p><p>Category totals cover only readable folders. The capacity above covers the whole disk.</p></div></div>
 ${missing.map((i) => `<div class="review"><div><b>${paths[i]}</b>Access denied · Unknown size</div>${button("grant" + i, "Allow and retry")}</div>`).join("")}
 ${read.map((i) => `<button class="row" data-cat="${i}">${badge(i)}<span>${categories[i]}<small>${paths[i]}</small></span><b>${data[i][1]} GB</b>${icon("next", 14)}</button>`).join("")}
 <div class="actions">${button("manage", "Manage folders")}${button("fail", "Simulate refresh failure")}</div>`);
  }
  let previous;
  root.addEventListener("click", (e) => {
    const el = e.target.closest("button,[data-cat]");
    if (!el) return;
    const id = el.id;
    if (el.dataset.cat !== undefined) {
      const i = Number(el.dataset.cat);
      modal(
        categories[i],
        `<p>${paths[i]} · ${data[i][1]} GB · Read only</p>` +
          files
            .filter((f) => f.c === i)
            .map(
              (f) =>
                `<div class="row"><span>${f.name}</span>${f.size} GB</div>`,
            )
            .join(""),
      );
      return;
    }
    if (id === "choose" || id === "manage") {
      previous = new Set(blocked);
      draft = [...scope];
      chooser();
    }
    if (id === "cancel") {
      blocked = previous;
      saved ? overview() : welcome();
    }
    if (id.startsWith("deny")) {
      const i = Number(id.slice(4));
      blocked.has(i) ? blocked.delete(i) : blocked.add(i);
      el.textContent = blocked.has(i) ? "Allow access" : "Deny access";
    }
    if (id === "start") {
      scope = [...draft];
      saved = null;
      scan();
    }
    if (id === "rescan" || id === "retry" || id === "fail") scan(id === "fail");
    if (id.startsWith("grant")) {
      blocked.delete(Number(id.slice(5)));
      scan();
    }
    if (id === "stop") {
      clearInterval(timer);
      if (saved) {
        overview("Stopped. Showing the previous scan.");
        return;
      }
      screen(
        `<div class="intro"><h1>Stopped</h1><p>Partial scan · No files changed. Retry to finish inspecting the selected folders.</p>${button("retry", "Retry scan", true)}${button("manage", "Manage folders")}</div>`,
      );
    }
  });
  welcome();
}
