// The app's pet drawings as SVG, copied from Sources/NotchFriend/PetView.swift. Shared by the web page and launch/images.html.
const COATS = {
  cat: [['Ginger', '#f29a45', '#cf6f24', '#fff0dc'], ['Silver', '#a9b4c2', '#74808f', '#f5f7fa'], ['Cream', '#f3dcb8', '#cda878', '#fffaf0']],
  dog: [['Golden', '#e5ab55', '#b87831', '#fff0d6'], ['Chocolate', '#a86b45', '#754327', '#f3dcc4'], ['Husky', '#98a5b5', '#667386', '#ffffff']],
};
const HEART = 'M12 21 C5 16 2 12 2 8 C2 5 4 3 7 3 C9 3 11 4 12 6 C13 4 15 3 17 3 C20 3 22 5 22 8 C22 12 19 16 12 21Z';

function pet(kind, coat = 0, pose = 'sit') {
  const [name, main, dark, light] = COATS[kind][coat], ink = '#2b1d18';
  const o = (x, y, rx, ry, c) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${c}"/>`;
  const f = (d, c) => `<path d="${d}" fill="${c}"/>`;
  const l = (d, c, w, extra = '') => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" ${extra}/>`;
  const paws = pose === 'peek' ? o(38, 65, 9, 6, light) + o(82, 65, 9, 6, light) : '';
  let s;
  if (pose === 'sleep') {
    s = '<g class="breathe">' + o(66, 76, 42, 23, main) + (kind === 'cat' ? l('M70 54 L70 64 M82 56 L81 66 M93 61 L90 69', dark, 4) : '')
      + l('M104 80 C102 98 66 98 48 93', dark, 9)
      + (kind === 'cat'
        ? f('M21 68 L20 46 L37 56Z M59 68 L60 46 L43 56Z', main) + o(40, 73, 22, 18, main) + o(40, 82, 8, 5, light) + f('M37 78 L43 78 L40 82Z', '#d8646a')
        : o(40, 72, 21, 18, main) + f('M25 56 C10 58 8 82 18 88 C28 86 30 70 31 62Z M55 56 C70 58 72 82 62 88 C52 86 50 70 49 62Z', dark) + o(40, 83, 12, 8, light) + o(40, 79, 5, 3.6, ink))
      + l('M27 74 C29 78 34 78 36 74 M44 74 C46 78 51 78 53 74', ink, 2) + '</g>'
      + '<g class="zz" fill="#fff" font-weight="700"><text x="78" y="50" font-size="13">z</text><text x="90" y="45" font-size="17">z</text></g>';
  } else if (kind === 'cat') {
    s = l('M82 90 C110 92 110 64 100 56', dark, 9, 'class="tail"')
      + f('M36 100 C34 72 44 58 60 58 C76 58 86 72 84 100Z', main) + o(60, 84, 12, 16, light)
      + f('M31 36 L33 5 L56 20Z M89 36 L87 5 L64 20Z', main) + f('M37 25 L38 13 L48 20Z M83 25 L82 13 L72 20Z', '#f0a0a0')
      + o(60, 40, 32, 26, main) + l('M60 15 L60 25 M51 17 L53 25 M69 17 L67 25', dark, 4)
      + '<g class="blink">' + o(46, 40, 7.5, 8, '#f7ec9a') + o(74, 40, 7.5, 8, '#f7ec9a') + '<g class="look">' + o(46, 40, 3.2, 6, ink) + o(74, 40, 3.2, 6, ink) + '</g></g>'
      + o(60, 53, 12, 8, light) + f('M56 48 L64 48 L60 53Z', '#d8646a')
      + l('M60 53 C59 58 54 58 53 55 M60 53 C61 58 66 58 67 55', ink, 2)
      + l('M42 52 L24 49 M42 56 L25 58 M78 52 L96 49 M78 56 L95 58', '#fff', 1.4, 'opacity=".8"')
      + o(49, 96, 8, 5, light) + o(71, 96, 8, 5, light) + paws;
  } else {
    s = l('M82 88 C100 88 106 74 102 64', dark, 9, 'class="tail"')
      + f('M35 100 C33 72 44 58 60 58 C76 58 87 72 85 100Z', main) + o(60, 88, 13, 14, light)
      + l('M42 68 C52 76 68 76 78 68', '#d63b2f', 6) + o(60, 77, 4.5, 4.5, '#f6c945')
      + o(60, 38, 30, 28, main) + f('M60 10 C52 16 52 34 54 44 L66 44 C68 34 68 16 60 10Z', light)
      + f('M38 16 C16 14 10 46 21 58 C33 60 38 40 42 26Z M82 16 C104 14 110 46 99 58 C87 60 82 40 78 26Z', dark)
      + '<g class="blink">' + o(47, 36, 6, 6.5, '#fff') + o(73, 36, 6, 6.5, '#fff') + '<g class="look">' + o(47, 36, 4, 4.6, ink) + o(73, 36, 4, 4.6, ink) + '</g></g>'
      + f('M55 58 L65 58 L65 64 C65 71 55 71 55 64Z', '#ee7f86') + o(60, 51, 16, 10, light) + o(60, 46, 6.5, 4.6, ink)
      + l('M60 50 L60 55 C58 60 51 59 50 55 M60 55 C62 60 69 59 70 55', ink, 2)
      + o(48, 96, 9, 5, light) + o(72, 96, 9, 5, light) + paws;
  }
  const box = { peek: '0 0 120 71', sleep: '0 30 120 70', sit: '0 0 120 100' }[pose];
  return `<svg class="pet ${pose}" viewBox="${box}" role="img" aria-label="${name} ${kind}">${s}</svg>`;
}
const heart = () => `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${HEART}" fill="#ff6b5b"/></svg>`;
