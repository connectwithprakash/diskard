function render() {
  $("nav").innerHTML = ["Compare", ...designs.map((d) => d[0])]
    .map(
      (n, i) =>
        `<button data-view="${i}" aria-pressed="${view === i}">${n}</button>`,
    )
    .join("");
  $("#grid").className = view ? "single" : "";
  $("#grid").innerHTML = designs
    .map(([name, desc], i) =>
      view && view !== i + 1
        ? ""
        : `<section><summary><div><b><em>${"ABC"[i]}</em>${name}</b><small>${desc}</small></div><button data-view="${view ? 0 : i + 1}" aria-label="${view ? "Compare all" : "Expand " + name}">${icon(view ? "close" : "expand")}</button></summary>
<article><div class="bar"><i></i><b>Overview</b><button class="scan" aria-label="Simulate rescan">${icon("refresh", 16)}</button></div><div class="content">${[native, visual, analytical][i]()}<div class="review"><div><b>42 GB</b><small>Potential savings</small></div><button class="primary cleanup">Review cleanup</button></div></div></article></section>`,
    )
    .join("");
}
function show(name, html) {
  dialog.innerHTML =
    `<div class="flex"><h2>${name}</h2><button aria-label="Close" onclick="dialog.close()">${icon("close")}</button></div>` +
    html;
  if (!dialog.open) dialog.showModal();
}
function review() {
  show(
    "Review cleanup",
    `<p>These files can be rebuilt or downloaded again. Your next build or app launch may take longer.</p>` +
      [
        [0, 0],
        [0, 1],
        [5, 0],
      ]
        .map(
          ([i, j]) =>
            `<label><input type="checkbox" checked value="${data[i][4][j]}"><span>${data[i][5][j]}</span>${data[i][4][j]} GB</label>`,
        )
        .join("") +
      '<button class="primary" id="preview"></button>',
  );
  const update = () => {
    const sum = [...dialog.querySelectorAll(":checked")].reduce(
      (s, e) => s + Number(e.value),
      0,
    );
    $("#preview").disabled = !sum;
    $("#preview").textContent = sum
      ? "Preview moving " + sum + " GB to Trash"
      : "Select files to preview";
    $("#preview").onclick = () =>
      show(
        "Cleanup preview",
        `<p>${sum} GB would move to Trash. Space becomes available after you empty Trash.</p><p>This is a simulation. No files changed.</p><button class="primary" onclick="dialog.close()">Done</button>`,
      );
  };
  dialog.querySelectorAll("input").forEach((e) => (e.onchange = update));
  update();
}
document.addEventListener("click", (e) => {
  const b = e.target.closest("button,[data-i]");
  if (!b) return;
  if (b.dataset.view !== undefined) {
    view = +b.dataset.view;
    render();
  }
  if (b.dataset.i !== undefined) {
    const [name, size, , , parts, names] = data[b.dataset.i];
    show(
      name + " · " + size + " GB",
      parts
        .map((v, j) => `<div class="row"><span>${names[j]}</span>${v} GB</div>`)
        .join("") +
        ([0, 5].includes(+b.dataset.i)
          ? '<button class="primary cleanup">Review all cleanup options</button>'
          : "<p>No cleanup suggested for this category.</p>"),
    );
  }
  if (b.matches(".cleanup")) review();
  if (b.matches(".scan")) {
    const status = b.previousElementSibling;
    status.textContent = "Scanning...";
    setTimeout(() => (status.textContent = "No changes"), 700);
    setTimeout(() => (status.textContent = "Overview"), 2200);
  }
});
document.onchange = (e) => {
  if (e.target.matches("select")) {
    period = e.target.selectedIndex;
    render();
    $("select").focus();
  }
};
render();
