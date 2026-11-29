// Shared by the slide format and the page format. Keeps the ticks of the
// checkboxes, such as those in a table of decisions, in this browser's
// localStorage, so that reloading the file does not clear them. The ticks
// stay in this browser: they are not written into the file and not shared.
// A checkbox is known by its item's text, so renaming an item clears its
// tick, and two items with the same text share one.
// A classic script, not a module: browsers refuse to load a module from a
// file:// page, and the material is meant to open without a server.
(() => {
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
