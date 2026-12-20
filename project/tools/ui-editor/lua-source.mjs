const controlTypes = new Set(['panel', 'button', 'text', 'texture', 'progress', 'edit', 'model', 'model2']);
const numericFields = new Set(['x', 'y', 'w', 'h', 'font_size', 'alpha', 'level']);
const stringFields = new Set(['text', 'normal_image', 'align']);
const geometry = ['x', 'y', 'w', 'h'];
const relative = { x: 'px', y: 'py', w: 'pw', h: 'ph' };

export function quoteLua(value) {
  return '"' + value.replace(/[\x00-\x1f\x7f"\\]/g, character => {
    if (character === '"' || character === '\\') return '\\' + character;
    return '\\' + String(character.charCodeAt(0)).padStart(3, '0');
  }) + '"';
}

function readQuoted(source, start) {
  let end = start + 1;
  while (end < source.length && source[end] !== source[start]) {
    if (source[end] === '\\') {
      end++;
      if (source[end] === '\r' && source[end + 1] === '\n') end++;
    }
    end++;
  }
  const raw = source.slice(start + 1, end);
  const escapes = { a: '\x07', b: '\b', f: '\f', n: '\n', r: '\r', t: '\t', v: '\v' };
  const value = raw.replace(/\\(z\s*|u\{[\da-fA-F]+\}|x[\da-fA-F]{2}|\d{1,3}|\r\n|[\s\S])/gu, (_, escape) => {
    if (escape[0] === 'z') return '';
    if (escape === '\r' || escape === '\n' || escape === '\r\n') return '\n';
    if (escape[0] === 'u' && escape.length > 1) {
      const code = Number.parseInt(escape.slice(2, -1), 16);
      return code <= 0x10ffff ? String.fromCodePoint(code) : '';
    }
    if (escape[0] === 'x' && escape.length === 3) return String.fromCharCode(Number.parseInt(escape.slice(1), 16));
    if (/^\d/.test(escape)) return String.fromCharCode(Number(escape));
    return escapes[escape] ?? escape;
  });
  return { end: Math.min(end + 1, source.length), value };
}

function longBracket(source, start) {
  const marker = /^\[(=*)\[/.exec(source.slice(start, start + 128));
  if (!marker) return null;
  const body = start + marker[0].length;
  const closing = `]${marker[1]}]`;
  const found = source.indexOf(closing, body);
  return {
    end: found < 0 ? source.length : found + closing.length,
    value: source.slice(body, found < 0 ? undefined : found).replace(/^\r?\n|^\r/, '').replace(/\r\n?/g, '\n'),
  };
}

function tokenize(source) {
  const tokens = [];
  const pairs = [];
  const blocks = [];
  let line = 1;
  let offset = 0;
  while (offset < source.length) {
    const start = offset;
    const char = source[start];
    let token;
    if (/\s/.test(char)) {
      offset++;
    } else if (source.startsWith('--', start)) {
      const long = longBracket(source, start + 2);
      const eol = source.indexOf('\n', start + 2);
      offset = long?.end ?? (eol < 0 ? source.length : eol);
    } else if (char === '"' || char === "'" || (char === '[' && longBracket(source, start))) {
      const literal = char === '[' ? longBracket(source, start) : readQuoted(source, start);
      offset = literal.end;
      token = { kind: 'string', value: literal.value };
    } else {
      const rest = source.slice(start);
      const word = /^[a-zA-Z_][a-zA-Z_0-9]*/.exec(rest);
      const number = /^(?:0[xX][\da-fA-F]+|(?:\d+\.(?!\.)\d*|\d+|\.\d+)(?:[eE][+-]?\d+)?)/.exec(rest);
      const symbol = /^(?:\.\.\.|\.\.|==|~=|<=|>=|\/\/|<<|>>|::)/.exec(rest);
      const raw = word?.[0] ?? number?.[0] ?? symbol?.[0] ?? char;
      offset += raw.length;
      token = { kind: word ? 'word' : number ? 'number' : 'symbol', value: raw };
    }
    if (token) {
      const index = tokens.length;
      Object.assign(token, { start, end: offset, line, scope: blocks.at(-1)?.index });
      tokens.push(token);
      if (token.kind === 'symbol') {
        if ('({['.includes(token.value)) pairs.push(index);
        const opener = { ')': '(', '}': '{', ']': '[' }[token.value];
        if (opener && tokens[pairs.at(-1)]?.value === opener) tokens[pairs.pop()].close = index;
      }
      if (token.kind === 'word') {
        const word = token.value;
        if (['function', 'if', 'repeat', 'for', 'while'].includes(word)) {
          blocks.push({ index, word, openingDo: word === 'for' || word === 'while' });
        } else if (word === 'do') {
          if (blocks.at(-1)?.openingDo) blocks.at(-1).openingDo = false;
          else blocks.push({ index, word });
        } else if (word === 'end' || word === 'until') {
          const block = blocks.pop();
          if (block) tokens[block.index].close = index;
        }
      }
    }
    line += (source.slice(start, offset).match(/\n/g) ?? []).length;
  }
  return tokens;
}

function split(tokens, first, last, semicolons = false) {
  const entries = [];
  let start = first;
  for (let i = first; i < last; i++) {
    const token = tokens[i];
    if (token.close !== undefined) {
      i = token.close;
    } else if (token.kind === 'symbol' && (token.value === ',' || (semicolons && token.value === ';'))) {
      if (i > start) entries.push({ first: start, last: i });
      start = i + 1;
    }
  }
  if (start < last) entries.push({ first: start, last });
  return entries;
}

function tableFields(tokens, open) {
  const fields = new Map();
  for (const { first, last } of split(tokens, open + 1, tokens[open].close, true)) {
    const key = tokens[first];
    if (key.kind === 'word' && tokens[first + 1].value === '=') {
      fields.set(key.value, { first: first + 2, last });
    } else if (key.value === '[' && key.close === first + 2 && tokens[first + 1].kind === 'string' && tokens[first + 3].value === '=') {
      fields.set(tokens[first + 1].value, { first: first + 4, last });
    }
  }
  return fields;
}

const precedence = { '..': 1, '+': 2, '-': 2, '*': 3, '/': 3, '//': 3, '%': 3, '^': 5 };

function literal(tokens, range, constants) {
  if (!range) return undefined;
  let position = range.first;
  function expression(minimum = 0) {
    if (position >= range.last) return undefined;
    const token = tokens[position++];
    let result;
    if (token.kind === 'string') result = token.value;
    else if (token.kind === 'number') result = Number(token.value);
    else if (token.value === 'true' || token.value === 'false') result = token.value === 'true';
    else if (token.value === '(') {
      result = expression();
      if (tokens[position++]?.value !== ')') return undefined;
    } else if (token.value === '-') {
      const value = expression(4);
      if (typeof value === 'number') result = -value;
    } else if (token.kind === 'word') result = constants.get(token.value);

    while (result !== undefined && position < range.last) {
      const next = tokens[position];
      const operator = next.value;
      const rank = precedence[operator];
      if (next.kind !== 'symbol' || !rank || rank < minimum) break;
      position++;
      const right = expression(rank + (operator === '^' || operator === '..' ? 0 : 1));
      if (operator === '..' && (typeof right === 'string' || typeof right === 'number') && (typeof result === 'string' || typeof result === 'number')) {
        result = String(result) + String(right);
        continue;
      }
      if (typeof result !== 'number' || typeof right !== 'number') return undefined;
      switch (operator) {
        case '+': result += right; break;
        case '-': result -= right; break;
        case '*': result *= right; break;
        case '/': result /= right; break;
        case '//': result = Math.floor(result / right); break;
        case '%': result -= Math.floor(result / right) * right; break;
        case '^': result **= right; break;
        default: return undefined;
      }
    }
    return result;
  }
  const value = expression();
  return position === range.last && (typeof value !== 'number' || Number.isFinite(value)) ? value : undefined;
}

function staticConstants(tokens) {
  const constants = new Map();
  const counts = new Map();
  for (let i = 0; i < tokens.length - 1; i++) {
    const token = tokens[i];
    if (token.kind === 'word' && /^[A-Z][A-Z0-9_]*$/.test(token.value) && tokens[i + 1].value === '=') {
      counts.set(token.value, (counts.get(token.value) ?? 0) + 1);
    }
  }
  for (let i = 0; i < tokens.length - 3; i++) {
    const token = tokens[i];
    const name = tokens[i + 1].value;
    if (token.value !== 'local' || token.scope !== undefined || tokens[i + 2].value !== '=' || counts.get(name) !== 1) continue;
    let last = i + 3;
    const line = tokens[last].line;
    while (last < tokens.length && tokens[last].line === line && tokens[last].value !== ';') {
      last = (tokens[last].close ?? last) + 1;
    }
    const value = literal(tokens, { first: i + 3, last }, constants);
    if (value !== undefined) constants.set(name, value);
  }
  return constants;
}

function builderAt(tokens, index) {
  const following = tokens.slice(index, index + 7).map(token => token.value);
  const [classWord, dot, type, colon, builder] = following;
  if (tokens[index].kind !== 'word' || classWord !== 'class' || dot !== '.' || !controlTypes.has(type) || colon !== ':' || builder !== 'builder') return null;
  const open = index + (following[5] === '(' ? 6 : 5);
  return tokens[open]?.kind === 'symbol' && tokens[open].value === '{' && tokens[open].close !== undefined ? { type, open } : null;
}

function findWrappers(tokens) {
  const names = new Map();
  const builders = new Set();
  for (let i = 0; i < tokens.length - 7; i++) {
    const [local, fn, name, args] = tokens.slice(i, i + 4);
    if (local.value !== 'local' || local.scope !== undefined || fn.value !== 'function' || name.kind !== 'word' || args.value !== '(' || args.close === undefined) continue;
    const ret = args.close + 1;
    if (tokens[ret]?.value !== 'return') continue;
    const builder = builderAt(tokens, ret + 1);
    if (!builder) continue;
    const close = tokens[builder.open].close;
    const trailing = tokens[close + 1]?.value === ')' ? close + 2 : close + 1;
    if (trailing !== fn.close) continue;
    const parameters = split(tokens, i + 4, args.close).map(range => tokens[range.first].value);
    names.set(name.value, { ...builder, parameters, after: fn.close });
    builders.add(ret + 1);
  }
  return { names, builders };
}

function reference(tokens, range) {
  if (!range) return null;
  const values = tokens.slice(range.first, range.last);
  if (!values.length || values[0].kind !== 'word') return null;
  let result = values[0].value;
  for (let i = 1; i < values.length;) {
    if (values[i].value === '.' && values[i + 1]?.kind === 'word') {
      result += '.' + values[i + 1].value;
      i += 2;
    } else if (values[i].value === '[' && values[i + 2]?.value === ']' && ['string', 'number', 'word'].includes(values[i + 1]?.kind)) {
      const key = values[i + 1];
      result += key.kind === 'string' ? '.' + key.value : `[${key.value}]`;
      i += 3;
    } else return null;
  }
  return result;
}

function assignedReference(tokens, index) {
  if (tokens[index - 1]?.value !== '=') return null;
  const last = index - 1;
  let first = last - 1;
  while (first >= 0) {
    if (tokens[first]?.value === ']' && tokens[first - 2]?.value === '[') first -= 3;
    else if (tokens[first - 1]?.value === '.') first -= 2;
    else break;
  }
  return reference(tokens, { first, last });
}

export function scanLua(source) {
  const tokens = tokenize(source);
  const constants = staticConstants(tokens);
  const wrappers = findWrappers(tokens);
  const nodes = [];
  const references = new Map();

  function locate(ref, scope) {
    while (true) {
      const node = references.get(ref)?.get(scope);
      if (node || scope === undefined) return node;
      scope = tokens[scope].scope;
    }
  }

  function remember(ref, scope, node) {
    if (!references.has(ref)) references.set(ref, new Map());
    references.get(ref).set(scope, node);
  }

  function editableRange(range) {
    for (let i = range.first + 1; i < range.last; i++) {
      if (source.slice(tokens[i - 1].end, tokens[i].start).includes('--')) return null;
    }
    return { start: tokens[range.first].start, end: tokens[range.last - 1].end };
  }

  function add(type, open, at, nestedName, nestedParent, wrapper, argumentsList) {
    const entries = tableFields(tokens, open);
    const alias = nestedName ?? assignedReference(tokens, at);
    const contextLine = nestedParent && wrapper ? nestedParent.line : tokens[at].line;
    const scope = tokens[at].scope;
    const ref = nestedParent ? nestedParent.ref && `${nestedParent.ref}.${alias}` : alias;
    const node = { id: `ui-${nodes.length + 1}`, name: alias ?? `${type} · ${contextLine}`, type, parentId: null, line: contextLine, fields: {}, dynamicFields: [] };
    nodes.push(node);

    function field(key) {
      const range = entries.get(key);
      if (!range) return {};
      if (wrapper) {
        const parameter = wrapper.parameters.indexOf(tokens[range.first].value);
        const fallback = tokens[range.first + 1]?.value === 'or' ? { first: range.first + 2, last: range.last } : null;
        if (parameter >= 0 && (range.first + 1 === range.last || fallback)) {
          const argument = argumentsList[parameter];
          const suppliedNil = argument?.first + 1 === argument?.last && tokens[argument.first]?.value === 'nil';
          return {
            value: argument && !suppliedNil ? literal(tokens, argument, constants) : literal(tokens, fallback, constants),
            range: argument,
            reference: reference(tokens, argument),
          };
        }
      }
      return { value: literal(tokens, range, constants), range: wrapper ? undefined : range, reference: reference(tokens, range) };
    }

    const parentRef = field('parent').reference;
    const parent = nestedParent?.node ?? locate(parentRef, scope);
    node.parentId = parent?.id ?? null;
    node.parentRef = parentRef ?? null;
    const externalLayer = /^game\.ui_base_parent(?:\.(?:l\d+|tooltip))?$/.test(parentRef ?? '');
    const defaultSize = externalLayer ? 1 : 32;
    const defaults = { x: 0, y: 0, w: parent ? parent.w : defaultSize, h: parent ? parent.h : defaultSize, text: '', normal_image: '', font_size: 16, align: 'topleft', is_show: true, alpha: 1, level: 0 };
    const keys = [...geometry, 'normal_image', 'is_show', 'alpha', 'level'];
    const textEntry = entries.get('text');
    if (type === 'text' || type === 'edit' || (textEntry && tokens[textEntry.first].value !== '{')) {
      keys.push('text', 'font_size', 'align');
    }
    for (const key of keys) {
      const { value, range } = field(key);
      const relativeKey = relative[key];
      if (relativeKey && entries.has(relativeKey)) {
        const scale = field(relativeKey).value;
        const size = key === 'x' || key === 'w' ? parent?.w : parent?.h;
        node[key] = typeof size === 'number' && typeof scale === 'number' ? size * scale : null;
        node.dynamicFields.push(key);
        continue;
      }
      const expected = numericFields.has(key) ? 'number' : stringFields.has(key) ? 'string' : 'boolean';
      const valid = typeof value === expected || (key === 'align' && typeof value === 'number');
      node[key] = valid ? value : entries.has(key) ? null : defaults[key];
      const edit = valid && range && editableRange(range);
      if (edit) {
        node.fields[key] = edit;
      } else if (!entries.has(key) && !wrapper) {
        const firstField = tokens[open + 1];
        const beforeField = source.slice(tokens[open].end, firstField.start);
        const indentation = /(?:\r\n|\n)([\t ]*)$/.exec(beforeField)?.[0];
        node.fields[key] = { insert: tokens[open].end, indentation };
      } else if ((!valid || range) && entries.has(key)) {
        node.dynamicFields.push(key);
      }
    }
    node.visible = node.is_show !== false;
    const referenceScope = nestedParent ? nestedParent.scope : scope;
    if (ref) remember(ref, referenceScope, node);
    for (const [key, range] of entries) {
      if (tokens[range.first]?.value !== '{' || tokens[range.first].close !== range.last - 1) continue;
      const childType = literal(tokens, tableFields(tokens, range.first).get('type'), constants);
      if (controlTypes.has(childType)) {
        add(childType, range.first, range.first, key, { node, ref, scope: referenceScope, line: contextLine }, wrapper, argumentsList);
      }
    }
  }

  for (let i = 0; i < tokens.length; i++) {
    if (!wrappers.builders.has(i)) {
      const builder = builderAt(tokens, i);
      if (builder) add(builder.type, builder.open, i);
    }
    const token = tokens[i];
    const wrapper = token.kind === 'word' && wrappers.names.get(token.value);
    const open = tokens[i + 1];
    if (wrapper && i > wrapper.after && open?.value === '(' && open.close !== undefined && !['.', ':', 'function'].includes(tokens[i - 1]?.value)) {
      add(wrapper.type, wrapper.open, i, undefined, undefined, wrapper, split(tokens, i + 2, open.close));
    }
  }
  return { nodes };
}

export function patchLua(source, changes) {
  if (!changes || typeof changes !== 'object' || Array.isArray(changes)) throw new Error('无效的控件修改');
  const nodes = new Map(scanLua(source).nodes.map(node => [node.id, node]));
  const edits = [];
  const insertions = new Map();
  for (const [id, update] of Object.entries(changes)) {
    const node = nodes.get(id);
    if (!node || !update || typeof update !== 'object' || Array.isArray(update)) throw new Error(`控件不存在或修改无效：${id}`);
    for (const [key, value] of Object.entries(update)) {
      if (!Object.hasOwn(node.fields, key)) throw new Error(`字段由 Lua 运行时计算或不支持编辑：${node.name} / ${key}`);
      const expected = numericFields.has(key) || (key === 'align' && typeof value === 'number') ? 'number' : stringFields.has(key) ? 'string' : 'boolean';
      if (typeof value !== expected || (expected === 'number' && !Number.isFinite(value))) throw new Error(`字段值无效：${key}`);
      if (expected === 'string' && value.length > 4000) throw new Error(`字段内容过长：${key}`);
      if ((key === 'w' || key === 'h' || key === 'font_size') && value < 0) throw new Error(`字段值不能为负数：${key}`);
      if (node[key] === value) continue;
      const replacement = expected === 'string' ? quoteLua(value) : String(value);
      const field = node.fields[key];
      if (field.insert !== undefined) {
        const insertion = insertions.get(field.insert) ?? { lines: [], indentation: field.indentation };
        insertion.lines.push(`${key} = ${replacement},`);
        insertions.set(field.insert, insertion);
      } else {
        edits.push({ ...field, replacement });
      }
    }
  }
  for (const [start, { lines, indentation }] of insertions) {
    const suffix = indentation || /\s/.test(source[start]) || source[start] === '}' ? '' : ' ';
    const separator = indentation ?? ' ';
    edits.push({ start, end: start, replacement: separator + lines.join(separator) + suffix });
  }
  edits.sort((a, b) => b.start - a.start || b.end - a.end);
  let previous = source.length;
  let patched = source;
  for (const { start, end, replacement } of edits) {
    if (end > previous) throw new Error('本次修改包含重复的 Lua 实参，请逐项修改');
    patched = patched.slice(0, start) + replacement + patched.slice(end);
    previous = start;
  }
  return patched;
}
