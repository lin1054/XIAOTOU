const width = 1920;
const height = 1080;
const snapSize = 8;
const $ = id => document.getElementById(id);
const viewport = $('viewport');
const artboard = $('artboard');
const icons = {
  studio: '<rect x="3" y="3" width="18" height="18" rx="4"/><path d="M3 9h18M9 9v12M13 13h4v4h-4z"/>',
  file: '<path d="M6 3h8l4 4v14H6zM14 3v5h4M9 12h6m-6 4h6"/>',
  panel: '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 9h18"/>',
  texture: '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="m4 16 5-5 4 4 3-3 4 4"/><circle cx="16" cy="8" r="1"/>',
  text: '<path d="M5 6h14M12 6v13m-3 0h6"/>',
  button: '<rect x="3" y="7" width="18" height="10" rx="3"/><path d="M9 12h6"/>',
  pointer: '<path d="m5 3 14 11-7 1-3 6z"/>',
  hand: '<path d="M8 11V5a2 2 0 0 1 4 0v4-5a2 2 0 0 1 4 0v6-4a2 2 0 0 1 4 0v8a7 7 0 0 1-7 7h-1c-2 0-4-1-5-3l-4-5a2 2 0 0 1 3-2l2 2"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  minus: '<path d="M5 12h14"/>',
  close: '<path d="m6 6 12 12M18 6 6 18"/>',
  image: '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="m4 16 5-5 4 4 3-3 4 4"/><circle cx="16" cy="8" r="1"/>',
  grid: '<rect x="4" y="4" width="16" height="16" rx="2"/><path d="M4 12h16M12 4v16"/>',
  eye: '<path d="M2 12s4-6 10-6 10 6 10 6-4 6-10 6S2 12 2 12Z"/><circle cx="12" cy="12" r="2.5"/>',
  save: '<path d="M4 4h13l3 3v13H4zM8 4v6h8V4M8 20v-6h8v6"/>',
  reload: '<path d="M19 10a7 7 0 1 0 0 4M19 5v5h-5"/>',
  monitor: '<rect x="3" y="4" width="18" height="13" rx="2"/><path d="M12 17v4m-4 0h8"/>',
  sliders: '<path d="M5 4v16m7-16v16m7-16v16M3 9h4m3 6h4m3-7h4"/>',
  search: '<circle cx="10.5" cy="10.5" r="5.5"/><path d="m15 15 4 4"/>',
};
const typeLabels = { panel: '面板', text: '文本', button: '按钮', texture: '贴图', progress: '进度条', edit: '输入框', model: '模型', model2: '模型' };
const alignments = { topleft: '左上', top: '上中', topright: '右上', left: '左中', center: '居中', right: '右中', bottomleft: '左下', bottom: '下中', bottomright: '右下', auto_newline: '自动换行' };
const state = {
  screens: [], doc: null, selected: null, changes: {}, dirty: false, busy: false,
  mode: 'select', hidden: true, grid: false, zoom: null, scale: 1, pan: { x: 0, y: 0 }, gesture: null,
  assets: null, imagesFor: null,
};

function element(tag, className, text) {
  const item = document.createElement(tag);
  if (className) item.className = className;
  if (text !== undefined) item.textContent = text;
  return item;
}

function fillIcon(item, name) {
  item.dataset.icon = name;
  item.setAttribute('aria-hidden', 'true');
  item.innerHTML = `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">${icons[name] ?? icons.panel}</svg>`;
  return item;
}

const icon = name => fillIcon(element('span'), name);
document.querySelectorAll('[data-icon]').forEach(item => fillIcon(item, item.dataset.icon));

async function api(path, data, method = 'GET') {
  const options = data ? { method, body: JSON.stringify(data), headers: { 'Content-Type': 'application/json' } } : {};
  const response = await fetch(path, options);
  const result = await response.json();
  if (!response.ok) throw new Error(result.error || `HTTP ${response.status}`);
  return result;
}

const screenUrl = id => `/api/screen?id=${encodeURIComponent(id)}`;
const imageUrl = path => `/api/asset?path=${encodeURIComponent(path)}`;
const currentNode = () => state.doc?.nodes.find(node => node.id === state.selected);
const editable = (node, key) => Boolean(node?.fields && Object.hasOwn(node.fields, key));
const hasFields = (node, keys) => keys.every(key => editable(node, key));

function status(message, kind = 'ok') {
  $('status').dataset.kind = kind;
  $('status').lastElementChild.textContent = message;
  $('status').title = message;
}

function toolbar() {
  $('save').disabled = !state.dirty || state.busy;
  $('reload').disabled = state.busy;
  $('new-screen').disabled = state.busy;
  $('add-control').disabled = !state.doc?.generated || state.busy;
  $('properties').inert = state.busy;
  $('select-mode').classList.toggle('active', state.mode === 'select');
  $('hand-mode').classList.toggle('active', state.mode === 'hand');
  $('select-mode').setAttribute('aria-pressed', state.mode === 'select');
  $('hand-mode').setAttribute('aria-pressed', state.mode === 'hand');
  $('grid-toggle').setAttribute('aria-pressed', state.grid);
  $('hidden-toggle').setAttribute('aria-pressed', state.hidden);
  viewport.classList.toggle('hand', state.mode === 'hand');
  const label = $('header-file');
  label.textContent = state.doc ? `界面 / ${state.doc.id}${state.dirty ? '  •' : ''}` : '小偷大作战 · Lua 工程';
  label.title = label.textContent;
}

function renderFiles() {
  const query = $('file-search').value.trim().toLocaleLowerCase();
  const rows = state.screens.filter(screen => `${screen.name} ${screen.id}`.toLocaleLowerCase().includes(query)).map(screen => {
    const row = element('button', 'file-row');
    row.type = 'button';
    row.title = screen.id;
    row.classList.toggle('selected', screen.id === state.doc?.id);
    row.append(icon(screen.generated ? 'studio' : 'file'), element('span', 'row-name', screen.name), element('span', 'row-meta', String(screen.count)));
    row.addEventListener('click', () => { if (!state.busy && screen.id !== state.doc?.id) discardDraft(() => loadScreen(screen.id)); });
    return row;
  });
  $('file-list').replaceChildren(...(rows.length ? rows : [element('p', 'list-empty', '没有匹配的界面。')]));
}

function layoutNodes() {
  const map = new Map((state.doc?.nodes ?? []).map(node => [node.id, node]));
  const layouts = new Map();
  const resolving = new Set();
  function resolve(node) {
    if (layouts.has(node.id)) return layouts.get(node.id);
    if (resolving.has(node.id)) return null;
    resolving.add(node.id);
    const parent = map.has(node.parentId) ? resolve(map.get(node.parentId)) : null;
    const positionKnown = Number.isFinite(node.x) && Number.isFinite(node.y) && (parent?.positionKnown ?? true);
    const layout = {
      node, depth: parent ? parent.depth + 1 : 0,
      x: (parent?.x ?? 0) + (node.x ?? 0), y: (parent?.y ?? 0) + (node.y ?? 0),
      w: node.w ?? parent?.w ?? 32, h: node.h ?? parent?.h ?? 32,
      visible: node.is_show !== false && (parent?.visible ?? true), positionKnown,
    };
    layouts.set(node.id, layout);
    resolving.delete(node.id);
    return layout;
  }
  for (const node of map.values()) resolve(node);
  return layouts;
}

function renderLayers() {
  const layouts = layoutNodes();
  $('layer-count').textContent = state.doc ? String(layouts.size) : '';
  const rows = [...layouts.values()].map(({ node, depth, visible, positionKnown }) => {
    const row = element('button', 'layer-row');
    row.type = 'button';
    row.title = `${node.name}${node.line ? ` · 第 ${node.line} 行` : ''}${positionKnown ? '' : ' · 运行时坐标'}`;
    row.classList.toggle('selected', node.id === state.selected);
    row.classList.toggle('hidden-node', !visible || !positionKnown);
    row.style.paddingLeft = `${8 + Math.min(6, depth) * 14}px`;
    row.append(icon(node.type), element('span', 'row-name', node.name));
    if (!positionKnown) row.append(element('span', 'row-meta', '动态'));
    else if (!visible) row.append(icon('eye'));
    row.addEventListener('click', () => selectNode(node.id));
    return row;
  });
  $('layer-list').replaceChildren(...(rows.length ? rows : [element('p', 'list-empty', state.doc?.generated ? '使用「添加控件」开始布局。' : '请选择界面文件。')]));
}

function addWarcraftText(target, text) {
  let color = null;
  for (const item of text.split(/(\|c[\da-f]{8}|\|r|\|n)/gi)) {
    if (/^\|c[\da-f]{8}$/i.test(item)) color = `#${item.slice(4)}`;
    else if (item.toLowerCase() === '|r') color = null;
    else if (item.toLowerCase() === '|n') target.append(document.createElement('br'));
    else if (color && item) {
      const span = element('span', '', item);
      span.style.color = color;
      target.append(span);
    } else if (item) target.append(document.createTextNode(item));
  }
}

function position(item, layout) {
  const { scale } = state;
  item.style.left = `${layout.x * scale}px`;
  item.style.top = `${layout.y * scale}px`;
  item.style.width = `${Math.max(1, layout.w * scale)}px`;
  item.style.height = `${Math.max(1, layout.h * scale)}px`;
}

function renderCanvas() {
  artboard.classList.toggle('grid', state.grid);
  artboard.style.setProperty('--grid-size', `${snapSize * state.scale * 4}px`);
  const imageNodes = [];
  let selection;
  const layouts = layoutNodes();
  const branches = new Map();
  for (const layout of layouts.values()) {
    const parent = layouts.has(layout.node.parentId) ? layout.node.parentId : null;
    if (!branches.has(parent)) branches.set(parent, []);
    branches.get(parent).push(layout);
  }
  for (const children of branches.values()) children.sort((a, b) => (a.node.level ?? 0) - (b.node.level ?? 0));
  function paintChildren(parent = null) {
    for (const layout of branches.get(parent) ?? []) {
      const { node, visible, positionKnown } = layout;
      if (positionKnown && (visible || state.hidden)) {
        const item = element('div', 'canvas-node');
        item.dataset.node = node.id;
        item.dataset.type = node.type;
        item.dataset.align = node.align ?? 'center';
        item.classList.toggle('is-hidden', !visible);
        item.style.fontSize = `${(node.font_size ?? 16) * 1.8 * state.scale}px`;
        position(item, layout);
        if (node.normal_image && node.type !== 'text') {
          item.classList.add('has-image');
          item.style.backgroundImage = `url("${imageUrl(node.normal_image)}")`;
        }
        if (node.text) {
          const caption = element('span', 'node-caption');
          addWarcraftText(caption, node.text);
          item.append(caption);
        }
        imageNodes.push(item);
        if (node.id === state.selected) selection = layout;
      }
      paintChildren(node.id);
    }
  }
  paintChildren();
  if (selection) {
    const outline = element('div', 'canvas-selection');
    position(outline, selection);
    outline.append(element('span', '', selection.node.name));
    if (hasFields(selection.node, ['w', 'h'])) {
      const handle = element('div', 'resize-handle');
      handle.dataset.handle = selection.node.id;
      handle.title = '拖动调整尺寸';
      outline.append(handle);
    }
    imageNodes.push(outline);
  }
  artboard.replaceChildren(...imageNodes);
  const message = $('canvas-message');
  message.hidden = Boolean(imageNodes.length);
  message.textContent = !state.doc ? '从左侧选择一个界面文件' : state.doc.generated && !layouts.size ? '空白界面 · 点击「添加控件」开始' : '没有可定位的静态控件';
}

function arrangeStage() {
  const rect = viewport.getBoundingClientRect();
  const fit = Math.min((rect.width - 44) / width, (rect.height - 62) / height, 1);
  state.scale = Math.max(.03, state.zoom ?? fit);
  const stage = $('stage');
  stage.style.width = `${width * state.scale}px`;
  stage.style.height = `${height * state.scale}px`;
  stage.style.left = `${(rect.width - width * state.scale) / 2 + state.pan.x}px`;
  stage.style.top = `${(rect.height - height * state.scale) / 2 + state.pan.y + 9}px`;
  $('fit').textContent = `${Math.round(state.scale * 100)}%`;
  renderCanvas();
}

function changed(node, values) {
  for (const [key, value] of Object.entries(values)) {
    if (!editable(node, key) || Object.is(node[key], value)) continue;
    node[key] = value;
    if (!state.doc.generated) (state.changes[node.id] ??= {})[key] = value;
    state.dirty = true;
  }
  toolbar();
  if (state.dirty) status('有未保存的修改', 'dirty');
}

function inputField(label, node, key, options = {}) {
  const wrapper = element('label', 'form-label', label);
  const control = element(options.multiline ? 'textarea' : options.choices ? 'select' : 'input');
  control.setAttribute('aria-label', label);
  control.dataset.field = key;
  control.disabled = !editable(node, key);
  if (control.tagName === 'INPUT') control.type = options.numeric ? 'number' : 'text';
  if (options.numeric) Object.assign(control, { step: 'any', min: options.min ?? -19200, max: options.max ?? 19200 });
  if (options.maxLength) control.maxLength = options.maxLength;
  if (options.multiline) control.rows = 3;
  if (options.choices) {
    if (!(node[key] in options.choices)) control.append(new Option(String(node[key] ?? '运行时值'), node[key] ?? ''));
    for (const [value, caption] of Object.entries(options.choices)) control.append(new Option(caption, value));
  }
  control.value = node[key] ?? '';
  function update() {
    if (!control.checkValidity() || options.numeric && !control.value.trim()) {
      return false;
    }
    changed(node, { [key]: options.numeric ? Number(control.value) : control.value });
    renderCanvas();
    return true;
  }
  if (key !== 'normal_image' && key !== 'name') control.addEventListener('input', update);
  control.addEventListener('change', () => {
    if (!update()) {
      control.reportValidity();
      control.value = node[key] ?? '';
      return;
    }
    if (key === 'name') renderLayers();
    if (key === 'normal_image' || key === 'name') renderProperties();
  });
  wrapper.append(control);
  return wrapper;
}

function section(title) {
  const container = element('section', 'prop-section');
  container.append(element('h3', '', title));
  return container;
}

function renderProperties() {
  const target = $('properties');
  const node = currentNode();
  if (!node) {
    target.replaceChildren(element('p', 'empty-inspector', '在画布或控件列表中选择一个控件。'));
    return;
  }
  const head = element('div', 'inspector-summary');
  const info = element('div');
  info.append(element('strong', '', node.name), element('small', '', `${typeLabels[node.type] ?? node.type}${node.line ? ` · Lua 第 ${node.line} 行` : ''}`));
  head.append(icon(node.type), info);
  const positionSection = section('位置与尺寸');
  const grid = element('div', 'prop-grid');
  for (const [key, label] of Object.entries({ x: 'X', y: 'Y', w: 'W', h: 'H' })) {
    grid.append(inputField(label, node, key, { numeric: true, min: key === 'w' || key === 'h' ? 1 : -19200 }));
  }
  positionSection.append(grid);
  const appearance = section('外观');
  if (state.doc.generated) appearance.append(inputField('名称', node, 'name', { maxLength: 80 }));
  if (node.type !== 'text' || node.normal_image) {
    const texturePath = inputField('贴图路径', node, 'normal_image', { maxLength: 400 });
    appearance.append(texturePath);
    if (node.normal_image) {
      const preview = element('img', 'asset-preview');
      preview.alt = '控件贴图预览';
      preview.src = imageUrl(node.normal_image);
      preview.addEventListener('error', () => preview.replaceWith(element('p', 'form-note', '浏览器无此贴图预览。')));
      appearance.append(preview);
    }
    const browse = element('button', 'button flat', '选择贴图');
    browse.disabled = !editable(node, 'normal_image');
    browse.addEventListener('click', () => showAssets(node.id));
    appearance.append(browse);
  }
  if (['text', 'button', 'edit'].includes(node.type) || node.text) {
    appearance.append(inputField('文字', node, 'text', { multiline: true, maxLength: 3000 }));
    appearance.append(inputField('字号', node, 'font_size', { numeric: true, min: 1, max: 200 }));
    appearance.append(inputField('对齐', node, 'align', { choices: alignments }));
  }
  const visibility = element('label', 'check-label');
  const check = element('input');
  check.type = 'checkbox';
  check.checked = node.is_show !== false;
  check.disabled = !editable(node, 'is_show');
  check.addEventListener('change', () => {
    changed(node, { is_show: check.checked });
    renderLayers();
    renderCanvas();
  });
  visibility.append(check, document.createTextNode('游戏中默认显示'));
  appearance.append(visibility);
  const origin = section('来源');
  origin.append(element('p', '', state.doc.id));
  if (!state.doc.generated) {
    origin.append(element('p', 'form-note', '灰色字段由 Lua 在运行时计算或继承。其他字段保存后会更新此文件。'));
  } else {
    const remove = element('button', 'button danger', '删除控件');
    remove.addEventListener('click', () => {
      const ids = new Set([node.id]);
      for (const item of state.doc.nodes) if (ids.has(item.parentId)) ids.add(item.id);
      const removeNodes = () => {
        state.doc.nodes = state.doc.nodes.filter(item => !ids.has(item.id));
        state.dirty = true;
        status('有未保存的修改', 'dirty');
        selectNode(null);
        toolbar();
      };
      if (ids.size > 1) confirmAction('同时删除此控件及其子控件？', '删除控件', removeNodes);
      else removeNodes();
    });
    origin.append(remove);
  }
  target.replaceChildren(head, positionSection, appearance, origin);
}

function selectNode(id) {
  state.selected = id;
  renderLayers();
  renderCanvas();
  renderProperties();
}

function acceptDocument(doc, retainSelection = false) {
  const previous = retainSelection ? state.selected : null;
  state.doc = doc;
  state.dirty = false;
  state.changes = {};
  const entry = { id: doc.id, name: doc.name, count: doc.nodes.length, generated: doc.generated };
  const existing = state.screens.findIndex(screen => screen.id === doc.id);
  if (existing === -1) state.screens.unshift(entry);
  else state.screens[existing] = entry;
  const initial = !retainSelection && doc.id === '难度选择.lua' ? doc.nodes.find(node => node.name === 'v.map')?.id : null;
  selectNode(doc.nodes.some(node => node.id === previous) ? previous : initial ?? null);
  renderFiles();
  toolbar();
}

function confirmAction(message, label, perform) {
  const dialog = $('confirm-dialog');
  dialog.returnValue = '';
  $('confirm-message').textContent = message;
  $('confirm-action').textContent = label;
  dialog.addEventListener('close', () => { if (dialog.returnValue === 'confirm') perform(); }, { once: true });
  dialog.showModal();
}

function discardDraft(perform) {
  if (state.dirty) confirmAction('当前界面还有未保存的修改。放弃这些修改？', '放弃修改', perform);
  else perform();
}

async function loadScreen(id, keepViewport = false) {
  state.busy = true;
  toolbar();
  status('正在读取界面');
  try {
    acceptDocument(await api(screenUrl(id)), keepViewport);
    if (!keepViewport) resetZoom();
    status('已读取 · 本地 Lua 工程');
  } catch (error) {
    status(error.message, 'error');
  } finally {
    state.busy = false;
    toolbar();
  }
}

async function loadProject() {
  try {
    state.screens = await api('/api/screens');
    renderFiles();
    const first = state.screens.find(item => item.id === '难度选择.lua') ?? state.screens[0];
    if (first) await loadScreen(first.id);
    else status('未识别到静态控件，可以新建界面。');
  } catch (error) {
    status(error.message, 'error');
  }
}

async function save() {
  if (!state.doc || state.busy || state.gesture || document.querySelector('dialog[open]')) return;
  const active = document.activeElement;
  if (active instanceof HTMLElement && /^(INPUT|TEXTAREA|SELECT)$/.test(active.tagName)) active.blur();
  if (!state.dirty) return;
  state.busy = true;
  toolbar();
  status('正在保存到 Lua');
  const { id, revision, generated, nodes } = state.doc;
  try {
    acceptDocument(await api(screenUrl(id), { revision, ...(generated ? { nodes } : { changes: state.changes }) }, 'PUT'), true);
    status(`已保存 · ${id}`);
  } catch (error) {
    status(error.message, 'error');
  } finally {
    state.busy = false;
    toolbar();
  }
}

function setMode(mode) {
  state.mode = mode;
  toolbar();
}

function resetZoom() {
  state.zoom = null;
  state.pan = { x: 0, y: 0 };
  arrangeStage();
}

function zoomBy(factor) {
  state.zoom = Math.min(2, Math.max(.035, state.scale * factor));
  arrangeStage();
}

const quantize = value => state.grid ? Math.round(value / snapSize) * snapSize : Math.round(value * 100) / 100;

viewport.addEventListener('pointerdown', event => {
  if (event.button !== 0 && event.button !== 1 || state.busy || state.gesture) return;
  const pan = event.button === 1 || state.mode === 'hand';
  const handle = event.target.closest('[data-handle]');
  const target = event.target.closest('[data-node]');
  const id = handle?.dataset.handle ?? target?.dataset.node;
  if (!pan) selectNode(id ?? null);
  const node = currentNode();
  if (!pan && !hasFields(node, handle ? ['w', 'h'] : ['x', 'y'])) return;
  viewport.classList.toggle('panning', pan);
  viewport.setPointerCapture(event.pointerId);
  const layout = node ? layoutNodes().get(node.id) : null;
  state.gesture = { pointer: event.pointerId, kind: pan ? 'pan' : handle ? 'size' : 'move', x: event.clientX, y: event.clientY, node, original: pan ? { ...state.pan } : { x: node.x, y: node.y, w: layout.w, h: layout.h } };
  event.preventDefault();
});

viewport.addEventListener('pointermove', event => {
  const rect = artboard.getBoundingClientRect();
  $('coords').textContent = `X ${Math.round((event.clientX - rect.left) / state.scale)}  Y ${Math.round((event.clientY - rect.top) / state.scale)}`;
  const gesture = state.gesture;
  if (!gesture || event.pointerId !== gesture.pointer) return;
  const dx = event.clientX - gesture.x;
  const dy = event.clientY - gesture.y;
  if (!gesture.moved && Math.hypot(dx, dy) < 3) return;
  gesture.moved = true;
  const { node, original } = gesture;
  if (gesture.kind === 'pan') {
    state.pan = { x: original.x + dx, y: original.y + dy };
    arrangeStage();
    return;
  }
  const bounded = (value, min) => Math.min(19200, Math.max(min, quantize(value)));
  if (gesture.kind === 'size') {
    changed(node, { w: bounded(original.w + dx / state.scale, 1), h: bounded(original.h + dy / state.scale, 1) });
  } else {
    changed(node, { x: bounded(original.x + dx / state.scale, -19200), y: bounded(original.y + dy / state.scale, -19200) });
  }
  renderCanvas();
  for (const input of $('properties').querySelectorAll('.prop-grid input')) input.value = node[input.dataset.field] ?? '';
});

function endGesture(event) {
  if (state.gesture?.pointer !== event.pointerId) return;
  state.gesture = null;
  viewport.classList.remove('panning');
}
viewport.addEventListener('pointerup', endGesture);
viewport.addEventListener('pointercancel', endGesture);
viewport.addEventListener('lostpointercapture', endGesture);
viewport.addEventListener('pointerleave', () => { if (!state.gesture) $('coords').textContent = 'X —  Y —'; });
viewport.addEventListener('wheel', event => {
  if (!event.ctrlKey && !event.metaKey) return;
  event.preventDefault();
  if (!state.gesture) zoomBy(event.deltaY < 0 ? 1.12 : 1 / 1.12);
}, { passive: false });

function renderAssets() {
  const query = $('asset-search').value.trim().toLocaleLowerCase();
  const matches = state.assets?.filter(path => path.toLocaleLowerCase().includes(query));
  const rows = (matches ?? []).slice(0, 90).map(path => {
    const item = element('button', 'asset-card');
    item.type = 'button';
    item.title = state.imagesFor ? path : `复制 ${path}`;
    const img = element('img');
    img.src = imageUrl(path);
    img.alt = '';
    img.loading = 'lazy';
    img.addEventListener('error', () => { img.style.visibility = 'hidden'; });
    item.append(img, element('span', '', path.split('/').at(-1)));
    item.addEventListener('click', async () => {
      const gamePath = path.replaceAll('/', '\\');
      if (state.imagesFor === currentNode()?.id && editable(currentNode(), 'normal_image')) {
        changed(currentNode(), { normal_image: gamePath });
        renderCanvas();
        renderProperties();
        $('asset-dialog').close();
      } else {
        try {
          await navigator.clipboard.writeText(gamePath);
          $('asset-dialog').close();
          status(`已复制 ${gamePath}`);
        } catch {
          const pathField = element('input');
          pathField.readOnly = true;
          pathField.value = gamePath;
          pathField.setAttribute('aria-label', '可复制的资源路径');
          pathField.className = 'asset-card';
          item.replaceWith(pathField);
          pathField.focus();
          pathField.select();
        }
      }
    });
    return item;
  });
  if (!rows.length) rows.push(element('p', 'list-empty', matches ? '没有匹配的素材。' : '正在读取素材…'));
  if (matches?.length > 90) rows.push(element('p', 'list-empty', `显示 ${matches.length} 个结果中的前 90 个。可继续搜索。`));
  $('asset-list').replaceChildren(...rows);
}

async function showAssets(nodeId = null) {
  state.imagesFor = nodeId;
  $('asset-search').value = '';
  renderAssets();
  $('asset-dialog').showModal();
  try {
    state.assets ??= await api('/api/assets');
    renderAssets();
  } catch (error) {
    $('asset-list').replaceChildren(element('p', 'list-empty', error.message));
  }
}

$('file-search').addEventListener('input', renderFiles);
$('asset-search').addEventListener('input', renderAssets);
$('save').addEventListener('click', save);
$('reload').addEventListener('click', () => discardDraft(() => state.doc ? loadScreen(state.doc.id, true) : loadProject()));
$('fit').addEventListener('click', resetZoom);
$('zoom-out').addEventListener('click', () => zoomBy(1 / 1.2));
$('zoom-in').addEventListener('click', () => zoomBy(1.2));
$('select-mode').addEventListener('click', () => setMode('select'));
$('hand-mode').addEventListener('click', () => setMode('hand'));
$('grid-toggle').addEventListener('click', () => { state.grid = !state.grid; toolbar(); renderCanvas(); });
$('hidden-toggle').addEventListener('click', () => { state.hidden = !state.hidden; toolbar(); renderCanvas(); });
$('assets').addEventListener('click', () => showAssets(editable(currentNode(), 'normal_image') ? state.selected : null));
$('new-screen').addEventListener('click', () => discardDraft(() => {
  $('new-form').reset();
  $('new-error').textContent = '';
  $('new-dialog').showModal();
}));
$('add-control').addEventListener('click', () => {
  const form = $('control-form');
  form.reset();
  const parents = state.doc.nodes.filter(node => ['panel', 'button'].includes(node.type));
  form.elements.parent.replaceChildren(new Option('画布根节点', ''), ...parents.map(node => new Option(node.name, node.id)));
  form.elements.parent.value = parents.some(node => node.id === state.selected) ? state.selected : '';
  $('control-dialog').showModal();
});
document.querySelectorAll('[data-close]').forEach(button => button.addEventListener('click', () => button.closest('dialog').close()));

$('new-form').addEventListener('submit', async event => {
  event.preventDefault();
  if (state.busy) return;
  const data = Object.fromEntries(new FormData(event.currentTarget));
  const submit = event.submitter;
  submit.disabled = true;
  state.busy = true;
  toolbar();
  $('new-error').textContent = '';
  try {
    acceptDocument(await api('/api/screens', data, 'POST'));
    resetZoom();
    $('new-dialog').close();
    status(`已创建并保存 · ${state.doc.id}`);
  } catch (error) {
    $('new-error').textContent = error.message;
  } finally {
    submit.disabled = false;
    state.busy = false;
    toolbar();
  }
});

$('control-form').addEventListener('submit', event => {
  event.preventDefault();
  const { type, name, parent } = Object.fromEntries(new FormData(event.currentTarget));
  const parentNode = state.doc.nodes.find(node => node.id === parent);
  const id = `control_${crypto.randomUUID().slice(0, 8)}`;
  const presets = { panel: [400, 230, '', 'UI\\thief\\tooltip-gold-body.tga'], text: [260, 46, '新文本', ''], button: [200, 60, '新按钮', 'uicustom\\通用按钮6.tga'], texture: [128, 128, '', 'UI\\thief\\difficulty-node.tga'] };
  const [w, h, text, normal_image] = presets[type];
  state.doc.nodes.push({
    id, type, name: name.trim() || typeLabels[type], parentId: parentNode?.id ?? null,
    x: Math.max(0, Math.round(((parentNode?.w ?? width) - w) / 2)), y: Math.max(0, Math.round(((parentNode?.h ?? height) - h) / 2)),
    w, h, text, normal_image, align: 'center', font_size: 20, is_show: true,
    fields: { name: true, x: true, y: true, w: true, h: true, text: true, normal_image: true, align: true, font_size: true, is_show: true },
  });
  state.dirty = true;
  $('control-dialog').close();
  selectNode(id);
  toolbar();
  status('已添加控件，保存后写入 Lua。', 'dirty');
});

document.addEventListener('keydown', event => {
  if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === 's') {
    event.preventDefault();
    save();
    return;
  }
  if (state.busy || document.querySelector('dialog[open]') || /^(INPUT|TEXTAREA|SELECT)$/.test(event.target.tagName)) return;
  if (event.key.toLowerCase() === 'v') setMode('select');
  if (event.key.toLowerCase() === 'h') setMode('hand');
  const node = currentNode();
  const steps = { ArrowLeft: ['x', -1], ArrowRight: ['x', 1], ArrowUp: ['y', -1], ArrowDown: ['y', 1] };
  if (steps[event.key] && node) {
    const [key, direction] = steps[event.key];
    event.preventDefault();
    changed(node, { [key]: Math.min(19200, Math.max(-19200, (node[key] ?? 0) + direction * (event.shiftKey ? 10 : 1))) });
    renderCanvas();
    renderProperties();
  }
});
window.addEventListener('beforeunload', event => { if (state.dirty) event.preventDefault(); });
new ResizeObserver(arrangeStage).observe(viewport);
toolbar();
loadProject();
