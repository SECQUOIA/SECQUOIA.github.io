'use strict';

// Behavioral regression test for assets/js/publications.js against the real built
// _site/publications/index.html and _site/members/index.html cross-links.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const rootDir = path.resolve(__dirname, '..');
const siteDir = process.argv[2] ? path.resolve(process.argv[2]) : path.join(rootDir, '_site');
const htmlPath = path.join(siteDir, 'publications/index.html');
const membersHtmlPath = path.join(siteDir, 'members/index.html');
const scriptPath = path.join(siteDir, 'assets/js/publications.js');

assert.ok(fs.existsSync(htmlPath), `Built HTML missing: ${htmlPath}`);
assert.ok(fs.existsSync(scriptPath), `Built script missing: ${scriptPath}`);

const pubApi = require(scriptPath);
const html = fs.readFileSync(htmlPath, 'utf8');

function decodeHtmlEntities(str) {
  return String(str)
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&ndash;/g, '–')
    .replace(/&mdash;/g, '—')
    .replace(/&middot;/g, '·');
}

function parseAttr(tag, name) {
  const re = new RegExp(`\\b${name}="([^"]*)"`, 'i');
  const m = tag.match(re);
  return m ? decodeHtmlEntities(m[1]) : '';
}

function createElement(tag, attrs = {}, text = '') {
  const listeners = {};
  const classes = new Set((attrs.class || '').split(/\s+/).filter(Boolean));
  const el = {
    nodeType: 1,
    tagName: tag.toUpperCase(),
    id: attrs.id || '',
    attrs: { ...attrs },
    hidden: Boolean(attrs.hidden),
    disabled: Boolean(attrs.disabled),
    value: attrs.value || '',
    style: {},
    href: '',
    download: '',
    clicked: false,
    focused: false,
    children: [],
    childNodes: [],
    _text: text,
    classList: {
      contains: (c) => classes.has(c),
      add: (c) => classes.add(c),
      remove: (c) => classes.delete(c),
    },
    get className() {
      return Array.from(classes).join(' ');
    },
    set className(v) {
      classes.clear();
      String(v || '').split(/\s+/).filter(Boolean).forEach((c) => classes.add(c));
    },
    get textContent() {
      if (this.children.length > 0 && !this._text) {
        return this.children.map((c) => c.textContent).join(' ');
      }
      return this._text;
    },
    set textContent(v) {
      this._text = String(v);
    },
    getAttribute(k) {
      return Object.prototype.hasOwnProperty.call(this.attrs, k) ? this.attrs[k] : null;
    },
    setAttribute(k, v) {
      this.attrs[k] = String(v);
    },
    appendChild(child) {
      this.children.push(child);
      this.childNodes.push(child);
      return child;
    },
    removeChild(child) {
      this.children = this.children.filter((c) => c !== child);
      this.childNodes = this.childNodes.filter((c) => c !== child);
      return child;
    },
    addEventListener(type, fn) {
      (listeners[type] ||= []).push(fn);
    },
    dispatchEvent(type) {
      (listeners[type] || []).forEach((fn) => fn({ target: this }));
    },
    click() {
      this.clicked = true;
      this.dispatchEvent('click');
    },
    focus() {
      this.focused = true;
    },
    querySelector(sel) {
      return this.querySelectorAll(sel)[0] || null;
    },
    querySelectorAll(sel) {
      const results = [];
      const walk = (node) => {
        for (const ch of node.children) {
          if (matches(ch, sel)) results.push(ch);
          walk(ch);
        }
      };
      walk(this);
      return results;
    },
  };
  return el;
}

function matches(el, sel) {
  if (sel === '.pub-filter-btn') return el.classList.contains('pub-filter-btn');
  if (sel === '.pub-filter-label') return el.classList.contains('pub-filter-label');
  if (sel === '.pub-filter-count') return el.classList.contains('pub-filter-count');
  if (sel === '.pub-item') return el.classList.contains('pub-item');
  if (sel === '.pub-item:not([hidden])') return el.classList.contains('pub-item') && !el.hidden;
  if (sel === '.pub-year-group') return el.classList.contains('pub-year-group');
  if (sel === '[data-year-nav-item]') return el.getAttribute('data-year-nav-item') !== null;
  if (sel === 'details.pub-bibtex') return el.tagName === 'DETAILS' && el.classList.contains('pub-bibtex');
  if (sel === 'details.pub-bibtex pre code') return el.tagName === 'CODE' && el._isBibtexCode === true;
  if (sel === '.pub-copy-btn') return el.classList.contains('pub-copy-btn');
  if (sel === 'summary') return el.tagName === 'SUMMARY';
  if (sel === 'code') return el.tagName === 'CODE';
  return false;
}

// Parse inline citation HTML into realistic multi-node childNodes (Text + <a> + Text + <em> + Text)
// preserving raw template whitespace/newlines just as a real browser DOM does.
function appendInlineCitationNodes(itemEl, citeHtml) {
  const tokenRe = /<(a|em)\b[^>]*>([\s\S]*?)<\/\1>/gi;
  let lastIdx = 0;
  let m;
  while ((m = tokenRe.exec(citeHtml)) !== null) {
    if (m.index > lastIdx) {
      itemEl.childNodes.push({
        nodeType: 3,
        textContent: decodeHtmlEntities(citeHtml.slice(lastIdx, m.index).replace(/<[^>]+>/g, '')),
      });
    }
    const inlineEl = createElement(m[1], {}, decodeHtmlEntities(m[2].replace(/<[^>]+>/g, '')));
    itemEl.childNodes.push(inlineEl);
    lastIdx = tokenRe.lastIndex;
  }
  if (lastIdx < citeHtml.length) {
    itemEl.childNodes.push({
      nodeType: 3,
      textContent: decodeHtmlEntities(citeHtml.slice(lastIdx).replace(/<[^>]+>/g, '')),
    });
  }
}

// Parse real built publications/index.html into lightweight DOM nodes.
function buildDomFromBuiltHtml(initialSearch = '', initialHash = '', opts = {}) {
  const root = createElement('body');
  const byId = {};
  const register = (el) => {
    if (el.id) byId[el.id] = el;
    return el;
  };

  const controls = register(createElement('div', { id: 'pub-controls', class: 'pub-controls', hidden: true }));
  const btnRe = /<button[^>]*class="[^"]*pub-filter-btn[^"]*"[^>]*>([\s\S]*?)<\/button>/g;
  let m;
  while ((m = btnRe.exec(html)) !== null) {
    const tag = m[0];
    const inner = m[1];
    const btn = createElement('button', {
      class: 'pub-filter-btn',
      'data-filter': parseAttr(tag, 'data-filter'),
      'aria-pressed': parseAttr(tag, 'aria-pressed'),
    });
    const labelMatch = inner.match(/<span class="pub-filter-label">([\s\S]*?)<\/span>/);
    const labelText = decodeHtmlEntities((labelMatch ? labelMatch[1] : inner).replace(/<[^>]+>/g, '')).trim();
    const labelEl = createElement('span', { class: 'pub-filter-label' }, labelText);
    const countEl = createElement('span', { class: 'pub-filter-count' }, '');
    btn.appendChild(labelEl);
    btn.appendChild(countEl);
    controls.appendChild(btn);
  }
  const searchInput = register(createElement('input', { id: 'pub-search', type: 'search' }));
  const resetBtn = register(createElement('button', { id: 'pub-reset-filters', hidden: true }, 'Reset filters'));
  const exportBtn = register(createElement('button', { id: 'pub-export-bib' }, 'Download filtered .bib'));
  const statusEl = register(createElement('p', { id: 'pub-filter-status' }, ''));
  controls.appendChild(searchInput);
  controls.appendChild(resetBtn);
  controls.appendChild(exportBtn);
  controls.appendChild(statusEl);
  root.appendChild(controls);

  const yearNav = register(createElement('nav', { id: 'pub-year-nav', class: 'pub-year-nav' }));
  const navLiRe = /<li data-year-nav-item="([^"]+)">/g;
  while ((m = navLiRe.exec(html)) !== null) {
    const li = createElement('li', { 'data-year-nav-item': decodeHtmlEntities(m[1]) });
    yearNav.appendChild(li);
  }
  root.appendChild(yearNav);

  const corpusCounts = { all: 0 };
  const yearsByType = {};

  const groupRe = /<section class="pub-year-group" data-year-group="([^"]+)">([\s\S]*?)<\/section>/g;
  while ((m = groupRe.exec(html)) !== null) {
    const yearVal = decodeHtmlEntities(m[1]);
    const groupBody = m[2];
    const groupEl = createElement('section', { class: 'pub-year-group', 'data-year-group': yearVal });

    const itemRe = /<li class="pub-item"([^>]*)>([\s\S]*?)<\/li>/g;
    let im;
    while ((im = itemRe.exec(groupBody)) !== null) {
      const attrsStr = im[1];
      const itemBody = im[2];
      const itemType = parseAttr(attrsStr, 'data-type');
      const itemEl = createElement('li', {
        class: 'pub-item',
        'data-type': itemType,
        'data-year': parseAttr(attrsStr, 'data-year'),
        'data-authors': parseAttr(attrsStr, 'data-authors'),
      });
      corpusCounts.all += 1;
      corpusCounts[itemType] = (corpusCounts[itemType] || 0) + 1;
      (yearsByType[itemType] ||= new Set()).add(yearVal);

      const splitIdx = itemBody.indexOf('<span class="pub-meta-actions">');
      const citePart = splitIdx >= 0 ? itemBody.slice(0, splitIdx) : itemBody;
      const metaPart = splitIdx >= 0 ? itemBody.slice(splitIdx) : '';

      appendInlineCitationNodes(itemEl, citePart);

      const metaEl = createElement('span', { class: 'pub-meta-actions' });
      const bibMatch = metaPart.match(/<details class="pub-bibtex">[\s\S]*?<pre><code>([\s\S]*?)<\/code><\/pre>[\s\S]*?<\/details>/);
      if (bibMatch) {
        const det = createElement('details', { class: 'pub-bibtex' });
        const summary = createElement('summary', { class: 'pub-badge' }, 'BibTeX');
        const pre = createElement('pre');
        const code = createElement('code', {}, decodeHtmlEntities(bibMatch[1]));
        code._isBibtexCode = true;
        pre.appendChild(code);
        det.appendChild(summary);
        det.appendChild(pre);
        metaEl.appendChild(det);
      }
      itemEl.appendChild(metaEl);
      groupEl.appendChild(itemEl);
    }
    root.appendChild(groupEl);
  }

  const downloads = [];
  const blobs = [];
  const replaceCalls = [];
  const clipboardWrites = [];
  const winListeners = {};
  const pendingTimers = new Map();
  let nextTimerId = 1;

  const locationObj = {
    pathname: '/publications/',
    search: initialSearch,
    hash: initialHash,
  };

  const doc = {
    body: root,
    getElementById: (id) => byId[id] || null,
    querySelectorAll: (sel) => root.querySelectorAll(sel),
    createElement: (tag) => {
      const el = createElement(tag);
      if (tag === 'a') {
        const origClick = el.click.bind(el);
        el.click = () => {
          origClick();
          downloads.push({ href: el.href, download: el.download });
        };
      }
      return el;
    },
  };

  class FakeBlob {
    constructor(parts, blobOpts) {
      this.parts = parts;
      this.type = blobOpts && blobOpts.type;
      this.text = parts.join('');
    }
  }

  const win = {
    document: doc,
    location: locationObj,
    Blob: FakeBlob,
    URL: {
      createObjectURL: (blob) => {
        blobs.push(blob);
        return `blob:mock/${blobs.length}`;
      },
      revokeObjectURL: () => {},
    },
    history: {
      replaceState: (_state, _title, url) => {
        replaceCalls.push(url);
        const [pathAndQuery, hashPart] = String(url).split('#');
        const qIdx = pathAndQuery.indexOf('?');
        locationObj.pathname = qIdx >= 0 ? pathAndQuery.slice(0, qIdx) : pathAndQuery;
        locationObj.search = qIdx >= 0 ? pathAndQuery.slice(qIdx) : '';
        locationObj.hash = hashPart !== undefined ? '#' + hashPart : '';
      },
    },
    navigator: {
      clipboard: {
        writeText: (txt) => {
          clipboardWrites.push(txt);
          return Promise.resolve();
        },
      },
    },
    addEventListener: (type, fn) => {
      (winListeners[type] ||= []).push(fn);
    },
    dispatchEvent: (type) => {
      (winListeners[type] || []).forEach((fn) => fn({ type }));
    },
    setTimeout: function (fn, delay) {
      if (this !== win) {
        throw new TypeError('Illegal invocation');
      }
      if (opts.manualTimers) {
        const id = nextTimerId++;
        pendingTimers.set(id, { fn, delay });
        return id;
      }
      fn();
      return 0;
    },
    clearTimeout: function (id) {
      if (this !== win) {
        throw new TypeError('Illegal invocation');
      }
      pendingTimers.delete(id);
    },
  };

  const flushTimers = () => {
    const queued = Array.from(pendingTimers.entries());
    pendingTimers.clear();
    queued.forEach(([, item]) => item.fn());
  };

  return {
    window: win,
    document: doc,
    win,
    doc,
    controls,
    searchInput,
    resetBtn,
    exportBtn,
    statusEl,
    yearNav,
    downloads,
    blobs,
    replaceCalls,
    clipboardWrites,
    corpusCounts,
    yearsByType,
    pendingTimers,
    flushTimers,
  };
}

// 1. Default unfiltered initialization with dynamically derived corpus counts
{
  const env = buildDomFromBuiltHtml('', '');
  const ctrl = pubApi.initPublications(env);
  const total = env.corpusCounts.all;
  const presentations = env.corpusCounts['Presentation'] || 0;
  const expectedExportable = total - presentations;

  assert.ok(total >= 100, `expected >= 100 publications, got ${total}`);
  assert.ok(presentations > 0, 'expected > 0 presentations');
  assert.equal(env.controls.hidden, false, 'controls should be revealed after initialization succeeds');
  assert.equal(ctrl.initialState.total, total);
  assert.equal(ctrl.initialState.shown, total);
  for (const [cat, expected] of Object.entries(env.corpusCounts)) {
    assert.equal(ctrl.initialState.categoryCounts[cat], expected, `category count mismatch for ${cat}`);
  }
  assert.equal(ctrl.initialState.exportableCount, expectedExportable, 'all non-presentation entries should be exportable');
  assert.equal(env.exportBtn.disabled, false);
  assert.equal(env.exportBtn.textContent, `Download filtered .bib (${expectedExportable})`);
  assert.equal(env.resetBtn.hidden, true);
  assert.equal(env.replaceCalls.length, 0, 'initial load must not mutate URL unnecessarily');

  const journalBtn = env.controls.querySelectorAll('.pub-filter-btn').find((b) => b.getAttribute('data-filter') === 'Journal Article');
  assert.equal(journalBtn.querySelector('.pub-filter-count').textContent, `(${env.corpusCounts['Journal Article']})`);
}

// 2. ?type=Preprint initializes filter, updates status, hides empty years, exports valid TeX-escaped .bib
{
  const env = buildDomFromBuiltHtml('?type=Preprint', '');
  const ctrl = pubApi.initPublications(env);
  const total = env.corpusCounts.all;
  const preprintCount = env.corpusCounts['Preprint'];
  assert.ok(preprintCount > 0);
  assert.equal(ctrl.initialState.activeType, 'Preprint');
  assert.equal(ctrl.initialState.shown, preprintCount);
  assert.equal(ctrl.initialState.exportableCount, preprintCount);
  assert.equal(env.statusEl.textContent, `Showing ${preprintCount} of ${total} entries (category: Preprint).`);
  assert.equal(env.resetBtn.hidden, false);

  const visibleNavYears = env.yearNav.querySelectorAll('[data-year-nav-item]')
    .filter((li) => !li.hidden)
    .map((li) => li.getAttribute('data-year-nav-item'));
  const expectedPreprintYears = Array.from(env.yearsByType['Preprint']);
  assert.deepEqual([...visibleNavYears].sort(), [...expectedPreprintYears].sort());

  env.exportBtn.click();
  assert.equal(env.downloads.length, 1);
  assert.equal(env.downloads[0].download, 'secquoia-publications-preprint.bib');
  const bibText = env.blobs[0].text;
  const entryHeaders = bibText.match(/^@[a-z]+\{[^,]+,/gm) || [];
  assert.equal(entryHeaders.length, preprintCount, 'exported .bib must contain exact visible preprint entries');

  // Verify zero unescaped & on non-URL/DOI lines across full Journal Article export (contains & venues)
  const journalEnv = buildDomFromBuiltHtml('?type=Journal%20Article', '');
  pubApi.initPublications(journalEnv);
  journalEnv.exportBtn.click();
  const journalBib = journalEnv.blobs[0].text;
  for (const line of journalBib.split(/\r?\n/)) {
    if (/^\s*(?:url|doi)\s*=/.test(line)) continue;
    assert.ok(!/(?<!\\)&/.test(line), `Unescaped & in exported BibTeX line: ${line}`);
  }
}

// 3. BibTeX field names are NOT indexed, and multi-node inline punctuation & collapsed whitespace work
{
  const fieldEnv = buildDomFromBuiltHtml('?q=booktitle', '');
  const fieldCtrl = pubApi.initPublications(fieldEnv);
  assert.equal(fieldCtrl.initialState.shown, 0, '?q=booktitle must not match BibTeX field names');

  // Phrase spanning inline <a> and <em> boundary with punctuation adjacency and extra spaces
  const phraseEnv = buildDomFromBuiltHtml('?q=' + encodeURIComponent('optimization.   AIChE   Journal'), '');
  const phraseCtrl = pubApi.initPublications(phraseEnv);
  assert.ok(phraseCtrl.initialState.shown >= 1, 'phrase spanning inline link/em boundary with extra spaces must match');

  const multiSpaceEnv = buildDomFromBuiltHtml('?q=' + encodeURIComponent('(2026).   A computational study'), '');
  const multiSpaceCtrl = pubApi.initPublications(multiSpaceEnv);
  assert.ok(multiSpaceCtrl.initialState.shown >= 1, 'phrase spanning year text node and title <a> node must match');
}

// 4. ?q=QUBO initializes search, preserves hash & unrelated params, debounces typing, and syncs on popstate
{
  const env = buildDomFromBuiltHtml('?q=QUBO&utm_source=test', '#year-2026', { manualTimers: true });
  const ctrl = pubApi.initPublications(env);
  assert.equal(env.searchInput.value, 'QUBO');
  assert.ok(ctrl.initialState.shown > 0 && ctrl.initialState.shown < env.corpusCounts.all);
  assert.match(env.statusEl.textContent, /search: "QUBO"/);

  // Rapid typing filters DOM immediately while coalescing replaceState + aria-live status until debounce fires
  env.searchInput.value = 'G';
  env.searchInput.dispatchEvent('input');
  env.searchInput.value = 'Gusev';
  env.searchInput.dispatchEvent('input');
  assert.equal(env.replaceCalls.length, 0, 'rapid typing must debounce replaceState');
  assert.equal(env.pendingTimers.size, 1, 'previous debounce timer must be cancelled');
  const visibleImmediately = env.doc.querySelectorAll('.pub-item:not([hidden])').length;
  assert.ok(visibleImmediately > 0 && visibleImmediately < env.corpusCounts.all, 'DOM filtering must remain immediate');
  env.flushTimers();
  assert.equal(env.replaceCalls.length, 1, 'debounced replaceState fires once');
  assert.ok(env.replaceCalls[0].includes('q=Gusev'));
  assert.ok(env.replaceCalls[0].includes('utm_source=test'));
  assert.ok(env.replaceCalls[0].endsWith('#year-2026'));

  // Switch to Journal Article button -> immediate URL sync preserving utm_source and #year-2026
  const journalBtn = env.controls.querySelectorAll('.pub-filter-btn').find((b) => b.getAttribute('data-filter') === 'Journal Article');
  journalBtn.click();
  assert.equal(env.replaceCalls.length, 2);
  assert.ok(env.replaceCalls[1].includes('type=Journal+Article'));

  // Simulate Browser Back (popstate) reverting URL to ?type=Preprint&utm_source=test
  env.win.location.search = '?type=Preprint&utm_source=test';
  env.win.location.hash = '';
  env.win.dispatchEvent('popstate');
  assert.equal(ctrl.getState().activeType, 'Preprint', 'popstate must sync activeType');
  assert.equal(env.searchInput.value, '', 'popstate must sync search input');
  assert.equal(env.doc.querySelectorAll('.pub-item:not([hidden])').length, env.corpusCounts['Preprint']);

  // Typing followed by change (Enter/blur) flushes URL sync immediately without waiting for timer
  env.searchInput.value = 'QUBO';
  env.searchInput.dispatchEvent('input');
  assert.equal(env.pendingTimers.size, 1);
  env.searchInput.dispatchEvent('change');
  assert.equal(env.pendingTimers.size, 0, 'change event must flush and cancel pending debounce timer');
  assert.ok(env.win.location.search.includes('q=QUBO'));

  // Reset filters -> clears type and q while retaining utm_source
  env.resetBtn.click();
  assert.equal(env.searchInput.value, '');
  assert.equal(env.win.location.search, '?utm_source=test');
}

// 5. Unknown or empty ?type= / ?q= degrades cleanly to 'all'
{
  const env = buildDomFromBuiltHtml('?type=NonExistentCategory&q=%20%20', '');
  const ctrl = pubApi.initPublications(env);
  assert.equal(ctrl.initialState.activeType, 'all');
  assert.equal(ctrl.initialState.query, '');
  assert.equal(ctrl.initialState.shown, env.corpusCounts.all);
}

// 6. Presentation filter disables Download filtered .bib and exports zero entries
{
  const env = buildDomFromBuiltHtml('?type=Presentation', '');
  const ctrl = pubApi.initPublications(env);
  assert.equal(ctrl.initialState.shown, env.corpusCounts['Presentation']);
  assert.equal(ctrl.initialState.exportableCount, 0);
  assert.equal(env.exportBtn.disabled, true);
  env.exportBtn.click();
  assert.equal(env.downloads.length, 0, 'must not trigger download when 0 exportable entries');
}

// 7. End-to-end member cross-links: every /publications/?q=... link in built members/index.html
//    is executed through real assets/js/publications.js and must yield >= 1 matching publication
{
  assert.ok(fs.existsSync(membersHtmlPath), `Built members HTML missing: ${membersHtmlPath}`);
  const membersHtml = fs.readFileSync(membersHtmlPath, 'utf8');
  const memberQueries = [];
  const qRe = /href="[^"]*\/publications\/(\?q=[^"]+)"/g;
  let qm;
  while ((qm = qRe.exec(membersHtml)) !== null) {
    memberQueries.push(decodeHtmlEntities(qm[1]));
  }
  assert.ok(memberQueries.length >= 16, `expected >= 16 member publication cross-links, found ${memberQueries.length}`);
  for (const searchStr of memberQueries) {
    const env = buildDomFromBuiltHtml(searchStr, '');
    const ctrl = pubApi.initPublications(env);
    assert.ok(ctrl.initialState.shown >= 1, `member cross-link ${searchStr} returned 0 matches in real publications.js`);
  }
}

// 8. Controls remain hidden if initialization fails partway through
{
  const env = buildDomFromBuiltHtml('', '');
  env.controls.querySelectorAll = () => { throw new Error('simulated init error'); };
  assert.throws(() => pubApi.initPublications(env), /simulated init error/);
  assert.equal(env.controls.hidden, true, '#pub-controls must remain hidden if init fails');
}

// 9. Copy BibTeX button wires clipboard write cleanly for every exportable entry
{
  const env = buildDomFromBuiltHtml('', '');
  pubApi.initPublications(env);
  const expectedExportable = env.corpusCounts.all - env.corpusCounts['Presentation'];
  const copyBtns = env.doc.querySelectorAll('.pub-copy-btn');
  assert.equal(copyBtns.length, expectedExportable, 'every non-presentation BibTeX block gets a Copy BibTeX button');
  copyBtns[0].click();
  assert.equal(env.clipboardWrites.length, 1);
  assert.match(env.clipboardWrites[0], /^@[a-z]+\{/);
}

console.log('Verified assets/js/publications.js URL sync, debounced search, popstate, dynamic counts, multi-node search, TeX-escaped .bib export, and all members/index.html cross-links');
