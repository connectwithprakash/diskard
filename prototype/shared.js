const $ = (s) => document.querySelector(s);
const designs = [
  ["Native", "Review cleanup by category."],
  ["Visual", "Explore the biggest storage categories."],
  ["Analytical", "See what grew since the last scan."],
];
const data = [
  [
    "Developer",
    124,
    "#427afa",
    "M8 6l-6 6 6 6M16 6l6 6-6 6M14 3l-4 18",
    [12, 24, 88],
    ["Xcode build files", "Package caches", "Projects"],
    [8, 17, 31],
  ],
  [
    "Applications",
    92,
    "#9461ee",
    "M9 4l10 16M15 4L5 20M3 15h18",
    [58, 18, 16],
    ["Creative tools", "Productivity", "Other apps"],
    [1, 4, 7],
  ],
  [
    "Documents",
    68,
    "#f59b32",
    "M5 3h9l5 5v13H5zM14 3v6h5M9 13h6M9 17h4",
    [36, 32],
    ["Downloads", "Local documents"],
    [2, 5, 10],
  ],
  [
    "Photos & video",
    52,
    "#ec6091",
    "M3 4h18v16H3zM3 16l6-6 5 5 3-3 4 4M16 8h1",
    [40, 12],
    ["Photo library", "Movies"],
    [0, 1, 3],
  ],
  [
    "AI models",
    44,
    "#10ad9c",
    "M12 2l10 6v9l-10 5-10-5V8zM2 8l10 6 10-6M12 14v8",
    [30, 14],
    ["Ollama", "Hugging Face"],
    [4, 11, 18],
  ],
  [
    "System Data",
    32,
    "#8391aa",
    "M3 5h18v6H3zM3 14h18v6H3zM6 8h1M6 17h1",
    [6, 26],
    ["App caches", "Other system files"],
    [1, 2, 5],
  ],
];
const icons = {
  expand: "M14 4h6v6M20 4l-7 7M10 20H4v-6M4 20l7-7",
  moon: "M20 15A9 9 0 0 1 9 3a9 9 0 1 0 11 12",
  refresh: "M20 10a8 8 0 1 0-1 7M20 4v6h-6",
  next: "M9 6l6 6-6 6",
  close: "M6 6l12 12M6 18L18 6",
};
const icon = (p, n = 18) =>
  `<svg width="${n}" height="${n}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${icons[p] || p}"/></svg>`;
let view = 0,
  period = 1;
const dialog = $("dialog");
$("#theme").innerHTML = icon("moon", 21);
$("#theme").onclick = () => document.body.classList.toggle("dark");
const title =
  '<div class="flex"><h2>Macintosh HD</h2><small>512 GB total</small></div>';
function native() {
  return (
    title +
    `<div><span class="big">100 GB</span> available<div class="stack">${data.map(([name, size, color], i) => `<button data-i="${i}" aria-label="${name}" style="flex:${size};background:${color}"></button>`).join("")}<span style="flex:100;background:var(--line)"></span></div><div class="flex"><small>412 GB used</small><small>80% full</small></div></div>
<h3>Storage by category</h3><div>${data.map(([name, size, c, path], i) => `<button class="row" data-i="${i}"><i class="icon" style="--c:${c}">${icon(path)}</i><span>${name}</span><b>${size} GB</b>${icon("next", 14)}</button>`).join("")}</div>`
  );
}
function visual() {
  let offset = 0;
  function arc(r, w, size, c, i, opacity = 1) {
    const html = `<circle cx="120" cy="120" r="${r}" stroke="${c}" fill="none" stroke-width="${w}" pathLength="512" stroke-dasharray="${size - 1.7} 512" stroke-dashoffset="${-offset}" opacity="${opacity}" data-i="${i}"><title>${data[i][0]} · ${size} GB</title></circle>`;
    offset += size;
    return html;
  }
  const inner = data.map(([, s, c], i) => arc(76, 28, s, c, i)).join("");
  offset = 0;
  const outer = data
    .map(([, s, c, , parts], i) =>
      parts
        .map((v, j) => arc(105, 25, v, c, i, [0.75, 0.48, 0.89][j]))
        .join(""),
    )
    .join("");
  return (
    title +
    `<div class="wheel"><svg viewBox="0 0 240 240"><circle cx="120" cy="120" r="90" stroke="var(--line)" fill="none" stroke-width="55"/>${inner + outer}</svg><div><span class="big">100</span><br><small>GB available</small></div></div><div class="legend">${data.map(([name, size, c], i) => `<button data-i="${i}"><i style="background:${c}"></i>${name}<b>${size} GB</b></button>`).join("")}</div>`
  );
}
function analytical() {
  const days = [7, 30, 90][period],
    delta = (d) => d[6][period],
    growth = data.reduce((v, d) => v + delta(d), 0);
  const series = [
    [0, 2, 2, 1, 6, 7, 12, 16],
    [
      0, 1, 2, 2, 8, 8, 7, 8, 13, 15, 15, 14, 16, 24, 25, 24, 30, 31, 30, 32,
      32, 34, 37, 37, 36, 38, 38, 39, 40, 40,
    ],
    [0, 3, 2, 10, 21, 18, 25, 26, 35, 39, 42, 43, 48, 66, 64, 70, 72, 74],
  ][period];
  const points = series
    .map(
      (v, i) =>
        (i * 320) / (series.length - 1) + "," + (116 - (106 * v) / growth),
    )
    .join(" ");
  return (
    title +
    `<div><div class="flex"><div><span class="big">412 GB</span> used</div><select aria-label="History range">${[7, 30, 90].map((n) => `<option ${days === n ? "selected" : ""}>${n} days</option>`).join("")}</select></div><p><span class="change">+${growth} GB</span> in ${days} days · 100 GB available</p>
<svg class="chart" viewBox="0 0 324 128" preserveAspectRatio="none"><defs><linearGradient id="fill" x2="0" y2="1"><stop stop-color="#387afa" stop-opacity=".32"/><stop offset="1" stop-color="#387afa" stop-opacity=".01"/></linearGradient></defs><path d="M0 10h320M0 63h320M0 116h320" stroke="var(--line)" stroke-dasharray="4 3"/><polygon points="0,128 ${points} 320,128" fill="url(#fill)"/><polyline points="${points}" stroke="#387afa" fill="none" stroke-width="2.7" stroke-linejoin="round"/><circle cx="320" cy="10" r="4" fill="#387afa"/></svg>
<div class="flex"><small>${412 - growth} GB · ${["Dec 8", "Nov 15", "Sep 16"][period]}</small><small>Dec 15 · 412 GB</small></div></div>
<div><div class="flex"><h3>Storage growth</h3><small>Used / Change</small></div>${[
      ...data,
    ]
      .sort((a, b) => delta(b) - delta(a))
      .map(
        (d) =>
          `<button class="row change" data-i="${data.indexOf(d)}"><span style="color:var(--ink);font-weight:400"><i style="background:${d[2]}"></i>${d[0]}</span><small>${d[1]} GB</small><b style="width:56px;text-align:right">+${delta(d)} GB</b></button>`,
      )
      .join("")}</div>`
  );
}
