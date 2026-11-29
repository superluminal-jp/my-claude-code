// Shared by the slide format and the page format. It shows the
// classification mark, and keeps the ticks of the checkboxes.
// A classic script, not a module: browsers refuse to load a module from a
// file:// page, and the material is meant to open without a server.
(() => {
// The classification mark, declared once on <body>:
//   <body data-confidentiality="2" data-limited-to="組織内">
// shows 機密性2情報 and 組織内限り at the top right of every slide, or at
// the top right of the page. The level is 1, 2, or 3, in half-width or
// full-width digits; any other value shows 2, and check.cjs reports it.
// data-limited-to is the scope before 限り. data-handling is a label shown as
// written, for one that is not a scope, such as 公開情報 or 複製禁止. Both
// may be left out; when both are given, the scope comes first. Without
// data-confidentiality there is no mark.
{
  const raw = document.body.dataset.confidentiality;
  if (raw !== undefined) {
    const level = { "1": "1", "2": "2", "3": "3", "１": "1", "２": "2", "３": "3" }[raw.trim()] ?? "2";
    const scope = (document.body.dataset.limitedTo ?? "").trim().replace(/限り$/, "");
    const handling = (document.body.dataset.handling ?? "").trim();
    const mark = () => {
      const box = document.createElement("p");
      box.className = "deck-mark";
      for (const text of [`機密性${level}情報`, scope && `${scope}限り`, handling]) {
        if (!text) continue;
        const part = document.createElement("span");
        part.textContent = text;
        box.append(part);
      }
      return box;
    };
    const slides = document.querySelectorAll(".slide");
    if (slides.length === 0) {
      (document.querySelector(".page") ?? document.body).prepend(mark());
    }
    slides.forEach((slide, index) => {
      // Read once, on the first slide; on the others it repeats.
      const box = mark();
      if (index > 0) box.setAttribute("aria-hidden", "true");
      // The row in the top padding, shared with the running head that
      // slide.js adds; whichever script runs first makes it.
      let row = slide.querySelector(":scope > .slide__header");
      if (!row) {
        row = document.createElement("div");
        row.className = "slide__header";
        slide.append(row);
      }
      row.append(box);
    });
  }
}

// The ticks of the checkboxes, such as those in a table of decisions, kept
// in this browser's localStorage so that reloading the file does not clear
// them. The ticks stay in this browser: they are not written into the file
// and not shared. A checkbox is known by its item's text, so renaming an
// item clears its tick, and two items with the same text share one.
const key = `deck-checks:${location.pathname}`;
let saved = {};
try {
  saved = JSON.parse(localStorage.getItem(key) ?? "{}") ?? {};
} catch {
  // Storage is unavailable (blocked, or a private window): the checkboxes
  // still work, and their ticks last until the page is closed.
}

const text = (element) => element.textContent.replace(/\s+/g, " ").trim();

document.querySelectorAll('input[type="checkbox"]').forEach((box, index) => {
  // A checkbox in a table row is named by the first cell of the row that
  // holds no control, as in the DADS selectable table; give it that name
  // for assistive technology when the markup gives it none.
  const label = box.closest("label");
  let name = label ? text(label) : "";
  if (!name) {
    const cell = Array.from(box.closest("tr")?.cells ?? []).find((each) => !each.querySelector("input"));
    if (!cell) return;
    name = text(cell);
    if (!box.hasAttribute("aria-label") && !box.hasAttribute("aria-labelledby")) {
      if (!cell.id) cell.id = `deck-check-${index + 1}`;
      box.setAttribute("aria-labelledby", cell.id);
    }
  }
  if (!name) return;
  if (typeof saved[name] === "boolean") box.checked = saved[name];
  box.addEventListener("change", () => {
    saved[name] = box.checked;
    try {
      localStorage.setItem(key, JSON.stringify(saved));
    } catch {
      // Not kept; see above.
    }
  });
});
})();
