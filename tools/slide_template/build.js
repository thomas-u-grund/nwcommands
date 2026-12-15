// Builds a teaching deck from a JSON spec, on the plain template approved on 2026-12-15:
// heading, picture or Stata output, two or three sentences; accent colour and logo follow the package.
const pptxgen = require("pptxgenjs"), fs = require("fs");
const spec = JSON.parse(fs.readFileSync(process.argv[2])); const out = process.argv[3];
const ACC = { nwcommands: "7F15F3", nwergm: "1E00E8", nwsaom: "007878", nwdynam: "BE00B3", nwrem: "CA0127", nwalaam: "027E29", nwlsm: "007A83", nwsbm: "986203" };
const RATIO = { nwcommands: 910/200, nwergm: 559/200, nwsaom: 667/200, nwdynam: 812/200, nwrem: 515/200, nwalaam: 673/200, nwlsm: 508/200, nwsbm: 561/200 };
const path = require("path");
const ROOT = path.resolve(__dirname, "..", "..");            // repository root
const R = p => path.isAbsolute(p) ? p : path.join(ROOT, p);  // paths in a spec are relative to it
const WEB = R("website/assets/images") + "/";
const INK = "1F1B2E", MUTED = "4A4560", BOX = "F4F4F7", F = "Calibri", MONO = "Courier New";
const pres = new pptxgen(); pres.layout = "LAYOUT_WIDE"; pres.title = spec.title; pres.theme = { headFontFace: F, bodyFontFace: F };
const made = {};
function master(pkg, kind) {
  const name = kind + " " + pkg;
  if (!made[name]) {
    const t = kind === "content" ? { x: .7, y: .4, w: 11.9, h: .9, fontSize: 34, color: INK, valign: "middle" }
            : kind === "section" ? { x: .8, y: 4.2, w: 11.7, h: 1.1, fontSize: 44, color: "FFFFFF", valign: "top" }
            : { x: .7, y: 2.3, w: 11.9, h: 1.3, fontSize: 44, color: INK, valign: "bottom" };
    pres.defineSlideMaster({ title: name, background: { color: kind === "section" ? ACC[pkg] : "FFFFFF" }, objects: [
      { placeholder: { options: { name: "title", type: "title", bold: true, fontFace: F, align: "left", margin: 0, ...t }, text: "" } } ] });
    made[name] = 1;
  }
  return name;
}
const text = (s, str, o) => s.addText(str, { fontFace: F, color: INK, margin: 0, isTextBox: true, valign: "top", ...o });
function body(s, paras, x, y, w, size = 20, h = 4.8) {
  text(s, paras.map((p, i) => ({ text: p, options: { breakLine: i < paras.length - 1 } })), { x, y, w, h, fontSize: size, paraSpaceAfter: 14 });
}
function codebox(s, x, y, w, lines, maxSize = 16) {
  const longest = Math.max(...lines.map(l => l.length), 1), avail = 7.25 - y;
  let size = Math.min(maxSize, Math.floor((w - .45) * 72 / (.6 * longest) * 2) / 2, Math.floor((avail - .25) * 72 / (1.2 * lines.length) * 2) / 2);
  size = Math.max(size, 10);
  const h = .3 + lines.length * size * 1.2 / 72;
  s.addShape(pres.ShapeType.rect, { x, y, w, h, fill: { color: BOX }, line: { color: BOX, width: 0 } });
  text(s, lines.join("\n"), { x: x + .2, y: y + .13, w: w - .3, h: h - .22, fontFace: MONO, fontSize: size });
}
function table(s, rows, x, y, w, colW, size, acc) {
  const data = rows.map((r, i) => r.map(c => ({ text: c, options: { bold: i === 0, color: i === 0 ? acc : INK } })));
  s.addTable(data, { x, y, w, colW, fontFace: F, fontSize: size, color: INK, valign: "middle", rowH: .5,
    border: { type: "solid", color: "D9D7E0", pt: .75 } });
}
for (const d of spec.slides) {
  const pkg = d.pkg || "nwcommands", acc = ACC[pkg];
  const kind = d.type === "title" ? "title" : d.type === "section" ? "section" : "content";
  const s = pres.addSlide({ masterName: master(pkg, kind) });
  s.addText(d.title, { placeholder: "title" });
  if (d.type === "title") {
    s.addImage({ path: WEB + (pkg === "nwcommands" ? "nwcommands-logo.png" : "packages/" + pkg + ".png"), x: .7, y: .6, h: .55, w: .55 * RATIO[pkg] });
    text(s, d.sub, { x: .7, y: 3.85, w: 11, h: .6, fontSize: 26, color: acc });
    text(s, "www.nwcommands.org", { x: .7, y: 6.6, w: 5, h: .4, fontSize: 16, color: MUTED });
  } else if (d.type === "section") {
    if (d.num) text(s, d.num, { x: .8, y: 1.6, w: 4, h: 2.3, fontSize: 150, bold: true, color: "FFFFFF" });
    text(s, d.sub, { x: .8, y: 5.45, w: 11, h: .5, fontSize: 22, color: "FFFFFF" });
  } else if (d.type === "pic") {
    const maxW = d.wide ? 7.4 : 6.9, maxH = d.code ? Math.min(4.75, 5.25 - d.code.length * 13 * 1.2 / 72) : 5.5;
    let w = maxW, h = w / d.ratio; if (h > maxH) { h = maxH; w = h * d.ratio; }
    s.addImage({ path: R(d.pic), x: .7, y: 1.5, w, h, altText: d.alt });
    if (d.code) codebox(s, .7, 1.5 + h + .15, Math.max(w, maxW), d.code);
    body(s, d.body, .7 + maxW + .55, 1.55, 13.33 - (.7 + maxW + .55) - .5);
  } else if (d.type === "pics") {
    d.pics.forEach((p, i) => {
      const bw = 5.9, bx = .7 + i * (bw + .2); let w = bw, h = w / p.ratio; if (h > 3.9) { h = 3.9; w = h * p.ratio; }
      s.addImage({ path: R(p.pic), x: bx, y: 1.45, w, h, altText: p.alt || d.title });
      if (p.caption) text(s, p.caption, { x: bx, y: 1.45 + h + .08, w: bw, h: .45, fontSize: 14, color: MUTED });
    });
    if (d.code) codebox(s, .7, 5.9, 11.9, d.code, 14);
    else if (d.body) body(s, d.body, .7, 5.9, 11.9, 18, 1.3);
  } else if (d.type === "out") {
    codebox(s, .7, 1.5, 8.0, d.code);
    body(s, d.body, 9.05, 1.5, 3.75);
  } else if (d.type === "text") {
    body(s, d.body, .7, 1.6, 10.2, d.size || 22, 5.4);
  } else if (d.type === "table") {
    table(s, d.rows, .7, 1.6, 11.9, d.colW, d.size || 18, acc);
    if (d.body) body(s, d.body, .7, 1.6 + .5 * d.rows.length + .5, 11, 20, 1.5);
  } else if (d.type === "activity") {
    body(s, [d.question], .7, 1.7, 7.2, 30, 2);
    body(s, d.body, .7, 3.9, 7.2, 20, 2.5);
    s.addImage({ path: R(d.qr), x: 9.0, y: 1.6, w: 3.4, h: 3.4, altText: "QR code of the exercise page" });
    text(s, d.url, { x: 8.4, y: 5.15, w: 4.6, h: .4, fontSize: 16, align: "center" });
  } else if (d.type === "exercise") {
    body(s, [d.task], .7, 1.6, 11.2, 22, 3.6);
    if (d.hint) text(s, [{ text: "Hint: ", options: { bold: true } }, { text: d.hint }], { x: .7, y: 1.6 + Math.ceil(d.task.length / 84) * .37 + .45, w: 11.2, h: 1.4, fontSize: 18, color: MUTED });
  }
  if (d.notes) s.addNotes(d.notes);
}
pres.writeFile({ fileName: out }).then(() => console.log(spec.slides.length + " slides"));
