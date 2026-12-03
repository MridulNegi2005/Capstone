// Public learning layer. The scene adapter keeps camera/material ownership in app.js.
const REPO = 'https://github.com/MridulNegi2005/Capstone';
// Printed parts link to their OpenSCAD source and print STL in hardware/.
// Bought parts (motor, boards, connectors, magnets, wires) have no files.
const printed = (id, title, text, scad, stl, pod = 'muscle') =>
  ({id, title, text, pod, source: `hardware/scad/${scad}.scad`, mesh: `hardware/stl/${stl}.stl`});
const bought = (id, title, text, pod = 'muscle') => ({id, title, text, pod, bought: true});
export const PARTS = [
  printed('outer_box','Enclosure','The shell holds the character cell and its docking interfaces.','v2/outer_box_v2','petg/outer_box_v2'),
  printed('top_plate','Top plate / lid','The top plate surrounds the recessed six-dot reading surface.','top_plate','petg/top_plate'),
  printed('dot_insert','Reading insert','The insert guides the six tactile dots at the reading surface.','dot_insert','resin/dot_tile'),
  printed('base_plate','Base plate','Supports the mechanism above the motor.','base_plate','petg/base_plate'),
  printed('cam','Cam disc','Six tracks select the six-dot pattern at each of 64 angular positions.','braille_cam','resin/cam'),
  printed('comb','Linkage guide','The comb keeps the followers aligned while allowing vertical motion.','linkage_comb','petg/comb'),
  ...Array.from({length:6}, (_,i) => printed(`linkage_${i+1}`,`Dot ${i+1} arm`,'A foot follows its cam track; the guided arm slides vertically to raise and lower this dot.',`arm_${i+1}`,`resin/arm_${i+1}`)),
  printed('finger_sheet','Finger sheet','A printed PETG sheet under the top plate. One flexible tongue presses on each arm and returns its dot down. It replaces six coil springs.','finger_sheet','petg/finger_sheet'),
  printed('electronics_sled','Electronics sled','One printed tray on the box floor. It holds the motor can, the MCP23017 under the motor and the ULN2003 against the back wall.','v2/electronics_sled_v2','petg/electronics_sled_v2'),
  printed('pogo_yoke','Pogo yoke','Two spring-arm carriers hold the dock connectors hard in their wall pockets.','v2/pogo_yoke_v2','petg/pogo_yoke_v2'),
  printed('yoke_frame','Yoke frame','A frame on the sled columns. It locks the yoke and holds the Hall sensor under the cam magnet path.','v2/electronics_sled_v2','petg/yoke_frame_v2'),
  bought('stepper','Stepper motor','One 28BYJ-48 motor rotates the cam to choose the complete dot pattern.'),
  bought('uln2003','Motor driver','The ULN2003 module switches current to the motor coils. It stands against the back wall.'),
  bought('hall','Hall sensor','The sensor detects the cam magnet to establish a reference position.'),
  bought('mcp23017','I/O expander','The MCP23017 board changes the two-wire bus from the dock into the four motor coil signals. It lies flat under the motor.'),
  bought('pogo_pads','Input dock connector','Flat contacts receive power and communication from the preceding box.'),
  bought('pogo_out','Output dock connector','Spring contacts connect this cell to the next one in the row.'),
  bought('cell_magnets','Dock magnets','Two magnets beside the connector help retain the docked joint.'),
  bought('cell_wiring','Cell wiring','The wiring connects the dock interface, driver, motor and Hall sensor.'),
  printed('pod_shell','Enclosure','The brain pod houses the controller and power input.','esp32_pod_shell','petg/brain_pod_shell','brain'),
  printed('pod_lid','Top lid','The removable lid closes the controller pod.','esp32_pod_lid','petg/brain_pod_lid','brain'),
  bought('esp32','ESP32 controller','The controller translates text into commands for the Braille mechanism.','brain'),
  printed('pod_switch_bar','Switch bar','Holds the three tactile switches behind the navigation buttons.','esp32_pod_switch_bar','petg/brain_pod_switch_bar','brain'),
  printed('nav_buttons','Navigation buttons','Previous, select and next buttons through the front wall.','nav_cap','resin/nav_button_select','brain'),
  bought('pod_switches','Tactile switches','Three 6x6 mm switches under the navigation buttons.','brain'),
  bought('pod_headers','Dupont plugs','The DevKit pins point down into Dupont plugs, so the board lifts out with no soldering.','brain'),
  bought('dc_jack','Power inlet','The barrel jack brings power into the controller pod.','brain'),
  bought('pogo_pins','Dock connector','This connector meets the first muscle pod.','brain'),
  bought('pod_magnets','Dock magnets','Magnets help hold the controller and first muscle pod together.','brain'),
  bought('pod_wiring','Controller wiring','The wiring connects the controller, power inlet, buttons and dock.','brain'),
];

export function fileLinks(container, part) {
  container.replaceChildren();
  const add = (label, href) => {
    const a = document.createElement('a'); a.textContent = label;
    a.href = href; a.target = '_blank'; a.rel = 'noopener noreferrer'; container.append(a);
  };
  if (part?.source) add('View editable CAD', `${REPO}/blob/main/${part.source}`);
  if (part?.mesh) add('Download STL', `${REPO}/raw/refs/heads/main/${part.mesh}`);
  if (part?.bought) {
    const n = document.createElement('span'); n.className = 'bought-note';
    n.textContent = 'Bought part. There is no print file.'; container.append(n);
  }
}

const LESSONS = [
  {title:'Two boxes, different jobs', text:'The controller pod is on the left. Each character cell beside it uses six tactile dots to display one Braille symbol. Let’s look inside.', overview:true},
  {title:'One motor turns the disc', text:'The stepper motor sits under the mechanism. Its output shaft turns the shaped disc above it to choose a dot pattern.', part:'stepper'},
  {title:'Six tracks choose six dots', text:'Every track has high and low sections. Rotating the disc changes which followers stand high. Together, the six tracks select a complete Braille pattern.', part:'cam'},
  {title:'Follow one dot', text:'This linkage slides up and down as its foot follows a track. Change between a and b to see dot 2 move. The other dots keep their pattern.', part:'linkage_2', demo:true},
  {title:'Try your own text', text:'Enter text here. Simulate plays through it; Step advances one encoded symbol. Capitals and numbers can add Braille indicator symbols.', target:'word', control:true},
  {title:'Look inside, or add a cell', text:'X-Ray fades the enclosure. Electronics reveals the boards and motor. Dimensions adds a size guide. Use + under Cells to extend the displayed row.', target:'btnXray', control:true},
  {title:'Connect real hardware, if you have it', text:'Hardware link is optional. USB or Bluetooth asks you to choose a physical cell running the matching firmware. Once connected, cell 1 follows your text and playback. You can use the whole simulator without connecting anything.', target:'hwdisc', control:true, hardware:true},
  {title:'Make the view yours', text:'Drag to rotate, scroll to zoom, and right-drag to pan. On a touchscreen, drag with one finger to rotate; use two fingers to zoom or pan. Reset view brings the whole assembly back.', target:'btnView', control:true},
  {title:'Explore a part. Make it your own.', text:'Open Explore parts to focus any component. View editable CAD opens its OpenSCAD source on GitHub; Download STL saves its printable mesh. The build guide explains assembly.', target:'exploreParts'},
];

export function initLearning(api) {
  const $ = id => document.getElementById(id);
  let step = -1, saved = null, returnFocus = null, highlighted = null, activePod = 'muscle', disclosures = null;
  const panel = $('learnPanel'), welcome = $('learnWelcome'), inspector = $('partsPanel');
  const closeWelcome = () => { if (welcome.open) welcome.close(); welcome.hidden = true; };
  const closeDisclosures = () => { $('hwdisc').open = false; $('encodingDetails').open = false; };
  const clearHighlight = () => { highlighted?.classList.remove('lesson-target'); highlighted = null; };
  const showControls = on => {
    if (document.body.classList.contains('railoff') === on) $('railToggle').click();
    if (on) $('tabCtl').click();
  };
  function end() {
    clearHighlight(); panel.hidden = true; closeWelcome();
    if (disclosures) { $('hwdisc').open = disclosures.hardware; $('encodingDetails').open = disclosures.encoding; disclosures = null; }
    document.body.classList.remove('learning','lesson-controls'); $('rail').inert = false; step = -1;
    api.clear();
    if (saved) { api.restore(saved); saved = null; }
    try { localStorage.setItem('braillix.tour.seen', '1'); } catch { /* optional */ }
    returnFocus?.focus();
  }
  function render() {
    clearHighlight(); api.clear(); closeDisclosures();
    const lesson = LESSONS[step];
    $('learnProgress').textContent = `${step + 1} / ${LESSONS.length}`;
    $('learnTitle').textContent = lesson.title; $('learnText').textContent = lesson.text;
    $('learnBack').disabled = step === 0;
    $('learnNext').textContent = step === LESSONS.length - 1 ? 'Finish tour' : 'Next';
    $('learnDemo').hidden = !lesson.demo;
    $('learnDemo').textContent = 'Watch a → b';
    if (lesson.overview) api.overview();
    else if (lesson.part) api.focus(lesson.part, lesson.demo);
    else api.home();
    // On phones the card replaces the rail during part lessons. Control lessons
    // keep the existing rail available; a compact card sits above the model.
    document.body.classList.toggle('lesson-controls', !!lesson.control);
    $('rail').inert = !lesson.control;
    if (matchMedia('(max-width:840px)').matches) showControls(!!lesson.control);
    else if (lesson.control) showControls(true);
    if (lesson.hardware) $('hwdisc').open = true;
    if (lesson.target) {
      highlighted = $(lesson.target); highlighted.classList.add('lesson-target');
      highlighted.scrollIntoView({block:'nearest'});
    }
    $('learnTitle').focus({preventScroll:true});
  }
  function start() {
    if (step >= 0) return;
    returnFocus = document.activeElement; closeParts();
    saved = api.save(); api.pause(); closeWelcome();
    disclosures = {hardware:$('hwdisc').open, encoding:$('encodingDetails').open}; closeDisclosures();
    document.body.classList.add('learning'); panel.hidden = false; step = 0; render();
  }
  function closeParts() {
    if (inspector.hidden) return;
    inspector.hidden = true; $('exploreParts').setAttribute('aria-expanded','false');
    api.clear(); if (saved) { api.restore(saved); saved = null; }
    document.body.classList.remove('inspecting');
    $('rail').inert = false;
  }
  function selectPart(part) {
    api.clear(); api.focus(part.id);
    $('partTitle').textContent = part.title; $('partText').textContent = part.text;
    fileLinks($('partFiles'), part);
    for (const b of $('partList').querySelectorAll('button')) b.setAttribute('aria-pressed', String(b.dataset.part === part.id));
  }
  function renderParts() {
    $('partList').replaceChildren();
    const list = PARTS.filter(p => p.pod === activePod && api.has(p.id));
    for (const part of list) {
      const li = document.createElement('li'), b = document.createElement('button');
      b.textContent = part.title; b.dataset.part = part.id; b.setAttribute('aria-pressed','false');
      b.addEventListener('click', () => selectPart(part)); li.append(b); $('partList').append(li);
    }
    for (const b of $('partPod').querySelectorAll('button')) b.setAttribute('aria-pressed', String(b.dataset.pod === activePod));
    if (list.length) selectPart(list[0]);
  }
  for (const b of $('partPod').querySelectorAll('button')) b.addEventListener('click', () => { activePod = b.dataset.pod; renderParts(); });
  $('exploreParts').addEventListener('click', () => {
    if (!inspector.hidden) { closeParts(); return; }
    if (step >= 0) end(); closeWelcome();
    saved = api.save(); api.pause(); inspector.hidden = false;
    document.body.classList.add('inspecting');
    $('rail').inert = true;
    $('exploreParts').setAttribute('aria-expanded','true');
    renderParts(); $('partsTitle').focus({preventScroll:true});
  });
  $('partsClose').addEventListener('click', () => { closeParts(); $('exploreParts').focus(); });
  $('startTour').addEventListener('click', start); $('replayTour').addEventListener('click', start);
  $('skipWelcome').addEventListener('click', () => { returnFocus = $('replayTour'); end(); });
  $('learnSkip').addEventListener('click', end);
  $('learnBack').addEventListener('click', () => { if (step > 0) { step--; render(); } });
  $('learnNext').addEventListener('click', () => { if (++step === LESSONS.length) end(); else render(); });
  $('learnDemo').addEventListener('click', () => {
    $('learnDemo').textContent = api.demo() === 1 ? 'Watch b → a' : 'Watch a → b';
  });
  document.addEventListener('keydown', e => {
    if (e.key !== 'Escape' || (step < 0 && inspector.hidden && welcome.hidden)) return;
    e.preventDefault(); e.stopImmediatePropagation();
    if (!inspector.hidden) { closeParts(); $('exploreParts').focus(); } else end();
  }, true);
  // Exploration changes must restore isolated materials before the scene changes.
  for (const id of ['btnXray','btnElec','btnView','btnAddCell','btnDelCell']) {
    $(id).addEventListener('click', () => { if (!inspector.hidden) closeParts(); }, true);
  }
  let seen = false;
  try { seen = localStorage.getItem('braillix.tour.seen') === '1'; } catch { /* show invitation */ }
  const ready = () => {
    api.ready();
    if (!seen) {
      welcome.hidden = false; api.pause(); welcome.showModal(); $('startTour').focus();
      try { localStorage.setItem('braillix.tour.seen', '1'); } catch { /* optional browser storage */ }
    }
    $('replayTour').disabled = false; $('exploreParts').disabled = false;
  };
  if (!seen) setTimeout(ready, matchMedia('(prefers-reduced-motion: reduce)').matches ? 0 : 900);
  else ready();
}

