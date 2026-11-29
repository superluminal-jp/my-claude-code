// The slide format's script. It builds the chapter lists and the running
// heads from the section slides, adds keyboard paging, and keeps the slide
// number in the URL. Without it the slides still scroll and print, but a toc
// slide is empty and no slide shows its chapter.
// A classic script, not a module: browsers refuse to load a module from a
// file:// page, and the slides are meant to open without a server.
(() => {
const slides = Array.from(document.querySelectorAll(".slide"));

// Chapters. A section slide opens a chapter, which runs to the next section
// slide; its h2 is the chapter's name. The name is written there only: the
// numbers, the list on a toc slide, the same list on each section slide with
// that chapter marked, and the running head above the heading of each slide
// of the chapter are built here, so that adding, renaming, or moving a chapter is
// one edit.
{
  const contentOf = (heading) => Array.from(heading.childNodes, (node) => node.cloneNode(true));
  const chapters = slides
    .filter((slide) => slide.dataset.layout === "section" && slide.querySelector("h2"))
    .map((slide, index) => {
      if (!slide.id) slide.id = `chapter-${index + 1}`;
      return { slide, heading: slide.querySelector("h2"), number: `${index + 1}. ` };
    });

  // The list of chapters as a DADS numbered list. On a toc slide (no current
  // chapter) each item links to its section slide; on a section slide the
  // current item holds that slide's own h2.
  const chapterList = (current) => {
    const list = document.createElement("ol");
    list.className = "dads-list dads-u-std-24N-150";
    list.dataset.marker = "number";
    list.dataset.spacing = "8";
    for (const chapter of chapters) {
      const item = document.createElement("li");
      const number = document.createElement("span");
      number.textContent = chapter.number;
      if (chapter === current) {
        item.setAttribute("aria-current", "true");
        item.append(number, chapter.heading);
      } else if (current) {
        item.append(number, ...contentOf(chapter.heading));
      } else {
        const link = document.createElement("a");
        link.className = "dads-link";
        link.href = `#${chapter.slide.id}`;
        link.append(number, ...contentOf(chapter.heading));
        item.append(link);
      }
      list.append(item);
    }
    return list;
  };

  slides
    .filter((slide) => slide.dataset.layout === "toc")
    .forEach((slide, index) => {
      const nav = document.createElement("nav");
      nav.className = "slide__body dads-toc";
      nav.dataset.align = "center";
      const heading = slide.querySelector("h2");
      if (heading) {
        if (!heading.id) heading.id = `toc-heading-${index + 1}`;
        nav.setAttribute("aria-labelledby", heading.id);
      }
      nav.append(chapterList(null));
      slide.append(nav);
    });

  for (const chapter of chapters) {
    const box = document.createElement("div");
    box.className = "dads-toc";
    box.append(chapterList(chapter));
    chapter.slide.append(box);
  }

  // The running head repeats what the section slide already says, so it is
  // hidden from assistive technology.
  let chapter = null;
  for (const slide of slides) {
    const layout = slide.dataset.layout;
    if (layout === "section") {
      chapter = chapters.find((each) => each.slide === slide) ?? chapter;
      continue;
    }
    if (!chapter || layout === "cover" || layout === "toc") continue;
    const head = document.createElement("p");
    head.className = "slide__running-head";
    head.setAttribute("aria-hidden", "true");
    head.append(chapter.number, ...contentOf(chapter.heading));
    // The row in the top padding, shared with the classification mark that
    // deck.js adds; whichever script runs first makes it.
    let row = slide.querySelector(":scope > .slide__header");
    if (!row) {
      row = document.createElement("div");
      row.className = "slide__header";
      slide.append(row);
    }
    row.prepend(head);
  }
}

let current = 0;

const go = (index) => {
  const target = slides[Math.max(0, Math.min(slides.length - 1, index))];
  target?.scrollIntoView({ block: "center" });
};

const observer = new IntersectionObserver(
  (entries) => {
    for (const entry of entries) {
      if (!entry.isIntersecting) continue;
      current = slides.indexOf(entry.target);
      history.replaceState(null, "", `#${current + 1}`);
    }
  },
  { threshold: 0.6 },
);
for (const slide of slides) observer.observe(slide);

const keys = {
  ArrowRight: () => go(current + 1),
  ArrowDown: () => go(current + 1),
  PageDown: () => go(current + 1),
  " ": () => go(current + 1),
  ArrowLeft: () => go(current - 1),
  ArrowUp: () => go(current - 1),
  PageUp: () => go(current - 1),
  Home: () => go(0),
  End: () => go(slides.length - 1),
};

document.addEventListener("keydown", (event) => {
  if (event.altKey || event.ctrlKey || event.metaKey) return;
  if (event.target.closest("a, button, select, textarea, summary")) return;
  // A ticked checkbox keeps the focus; let it have Space, but page on the
  // other keys so that the talk goes on.
  if (event.target.matches("input") && (event.target.type !== "checkbox" || event.key === " ")) return;
  const action = keys[event.key];
  if (!action) return;
  event.preventDefault();
  action();
});

// The hash is a slide number, or the id of an element that this script gave
// its id after the browser had looked for it, such as #chapter-2.
const hash = decodeURIComponent(location.hash.slice(1));
const fromHash = Number.parseInt(hash, 10);
const byId = hash && document.getElementById(hash)?.closest(".slide");
if (fromHash >= 1) go(fromHash - 1);
else if (byId) go(slides.indexOf(byId));
})();
