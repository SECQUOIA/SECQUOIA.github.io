'use strict';

// Behavioral regression test for assets/js/publications.js against the real built _site/4-publications.html.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const rootDir = path.resolve(__dirname, '..');
const siteDir = process.argv[2] ? path.resolve(process.argv[2]) : path.join(rootDir, '_site');
const htmlPath = path.join(siteDir, '4-publications.html');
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

function stripTags(str) {
  return decodeHtmlEntities(String(str).replace(/<[^>]+>/g, ' ')).replace(/\s+/g, ' ').trim();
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

// Parse real built 4-publications.html into lightweight DOM nodes.
function buildDomFromBuiltHtml(initialSearch = '', initialHash = '') {
  const root = createElement('body');
  const byId = {};
  const register = (el) => {
    if (el.id) byId[el.id] = el;
    return el;
  };

  // Controls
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
    const labelEl = createElement('span', { class: 'pub-filter-label' }, stripTags(labelMatch ? labelMatch[1] : inner));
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

  // Year nav
  const yearNav = register(createElement('nav', { id: 'pub-year-nav', class: 'pub-year-nav' }));
  const navLiRe = /<li data-year-nav-item="([^"]+)">/g;
  while ((m = navLiRe.exec(html)) !== null) {
    const li = createElement('li', { 'data-year-nav-item': decodeHtmlEntities(m[1]) });
    yearNav.appendChild(li);
  }
  root.appendChild(yearNav);

  // Year groups and pub items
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
      const itemEl = createElement('li', {
        class: 'pub-item',
        'data-type': parseAttr(attrsStr, 'data-type'),
        'data-year': parseAttr(attrsStr, 'data-year'),
        'data-authors': parseAttr(attrsStr, 'data-authors'),
      });

      const splitIdx = itemBody.indexOf('<span class="pub-meta-actions">');
      const citePart = splitIdx >= 0 ? itemBody.slice(0, splitIdx) : itemBody;
      const metaPart = splitIdx >= 0 ? itemBody.slice(splitIdx) : '';

      itemEl.childNodes.push({ nodeType: 3, textContent: stripTags(citePart) });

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

  const locationObj = {
    pathname: '/4-publications.html',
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
    constructor(parts, opts) {
      this.parts = parts;
      this.type = opts && opts.type;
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
    setTimeout: (fn) => { fn(); return 0; },
  };

  return { window: win, document: doc, win, doc, controls, searchInput, resetBtn, exportBtn, statusEl, yearNav, downloads, blobs, replaceCalls, clipboardWrites };
}

// 1. Default unfiltered initialization
{
  const env = buildDomFromBuiltHtml('', '');
  const ctrl = pubApi.initPublications(env);
  assert.equal(env.controls.hidden, false, 'controls should be revealed when JS runs');
  assert.equal(ctrl.initialState.total, 121);
  assert.equal(ctrl.initialState.shown, 121);
  assert.equal(ctrl.initialState.categoryCounts['Journal Article'], 49);
  assert.equal(ctrl.initialState.categoryCounts['Conference Proceedings'], 23);
  assert.equal(ctrl.initialState.categoryCounts['Preprint'], 13);
  assert.equal(ctrl.initialState.categoryCounts['Presentation'], 29);
  assert.equal(ctrl.initialState.exportableCount, 92, 'all 92 non-presentation entries should be exportable');
  assert.equal(env.exportBtn.disabled, false);
  assert.equal(env.exportBtn.textContent, 'Download filtered .bib (92)');
  assert.equal(env.resetBtn.hidden, true);
  assert.equal(env.replaceCalls.length, 0, 'initial load must not mutate URL unnecessarily');

  // Verify category button count text updated dynamically
  const journalBtn = env.controls.querySelectorAll('.pub-filter-btn').find((b) => b.getAttribute('data-filter') === 'Journal Article');
  assert.equal(journalBtn.querySelector('.pub-filter-count').textContent, '(49)');
}

// 2. ?type=Preprint initializes filter, updates status, hides empty years, exports only visible preprints
{
  const env = buildDomFromBuiltHtml('?type=Preprint', '');
  const ctrl = pubApi.initPublications(env);
  assert.equal(ctrl.initialState.activeType, 'Preprint');
  assert.equal(ctrl.initialState.shown, 13);
  assert.equal(ctrl.initialState.exportableCount, 13);
  assert.match(env.statusEl.textContent, /Showing 13 of 121 entries \(category: Preprint\)/);
  assert.equal(env.resetBtn.hidden, false);

  const visibleNavYears = env.yearNav.querySelectorAll('[data-year-nav-item]').filter((li) => !li.hidden).map((li) => li.getAttribute('data-year-nav-item'));
  assert.ok(visibleNavYears.includes('2026'), '2026 has preprints');
  assert.ok(!visibleNavYears.includes('2014'), '2014 has no preprints and must be hidden from year nav');

  // Trigger .bib download
  env.exportBtn.click();
  assert.equal(env.downloads.length, 1);
  assert.equal(env.downloads[0].download, 'secquoia-publications-preprint.bib');
  const bibText = env.blobs[0].text;
  const entryHeaders = bibText.match(/^@[a-z]+\{[^,]+,/gm) || [];
  assert.equal(entryHeaders.length, 13, 'exported .bib must contain exact 13 visible preprint entries');
}

// 3. ?q=QUBO initializes search and updates URL cleanly on interaction while preserving hash and unrelated params
{
  const env = buildDomFromBuiltHtml('?q=QUBO&utm_source=test', '#year-2026');
  const ctrl = pubApi.initPublications(env);
  assert.equal(env.searchInput.value, 'QUBO');
  assert.ok(ctrl.initialState.shown > 0 && ctrl.initialState.shown < 121);
  assert.match(env.statusEl.textContent, /search: "QUBO"/);

  // Switch to Journal Article button -> replaceState preserves utm_source and #year-2026
  const journalBtn = env.controls.querySelectorAll('.pub-filter-btn').find((b) => b.getAttribute('data-filter') === 'Journal Article');
  journalBtn.click();
  assert.equal(env.replaceCalls.length, 1);
  assert.ok(env.replaceCalls[0].includes('utm_source=test'), 'must preserve unrelated query params');
  assert.ok(env.replaceCalls[0].includes('type=Journal+Article'), 'must encode type param');
  assert.ok(env.replaceCalls[0].includes('q=QUBO'), 'must preserve q param');
  assert.ok(env.replaceCalls[0].endsWith('#year-2026'), 'must preserve URL hash');

  // Reset filters -> clears type and q while retaining utm_source and hash
  env.resetBtn.click();
  assert.equal(env.searchInput.value, '');
  assert.equal(env.location?.search ?? env.win.location.search, '?utm_source=test');
  assert.equal(env.win.location.hash, '#year-2026');
}

// 4. Unknown or empty ?type= / ?q= degrades cleanly to 'all'
{
  const env = buildDomFromBuiltHtml('?type=NonExistentCategory&q=%20%20', '');
  const ctrl = pubApi.initPublications(env);
  assert.equal(ctrl.initialState.activeType, 'all');
  assert.equal(ctrl.initialState.query, '');
  assert.equal(ctrl.initialState.shown, 121);
}

// 5. Presentation filter disables Download filtered .bib and exports zero entries
{
  const env = buildDomFromBuiltHtml('?type=Presentation', '');
  const ctrl = pubApi.initPublications(env);
  assert.equal(ctrl.initialState.shown, 29);
  assert.equal(ctrl.initialState.exportableCount, 0);
  assert.equal(env.exportBtn.disabled, true);
  env.exportBtn.click();
  assert.equal(env.downloads.length, 0, 'must not trigger download when 0 exportable entries');
}

// 6. Diacritic-insensitive member cross-link search (?q=Cabeza, Andres & ?q=Tristan, Carolina & ?q=Lee, Albert)
{
  for (const [query, expectedCount] of [
    ['Cabeza, Andres', 4],
    ['Tristan, Carolina', 5],
    ['Lee, Albert', 6],
    ['Gusev, Sergey', 2],
    ['Kim, Woosik', 1],
  ]) {
    const env = buildDomFromBuiltHtml(`?q=${encodeURIComponent(query)}`, '');
    const ctrl = pubApi.initPublications(env);
    assert.equal(ctrl.initialState.shown, expectedCount, `expected ${expectedCount} matches for ?q=${query}, got ${ctrl.initialState.shown}`);
  }
}

// 7. Copy BibTeX button wires clipboard write cleanly
{
  const env = buildDomFromBuiltHtml('', '');
  pubApi.initPublications(env);
  const copyBtns = env.doc.querySelectorAll('.pub-copy-btn');
  assert.equal(copyBtns.length, 92, 'every non-presentation BibTeX block gets a Copy BibTeX button');
  copyBtns[0].click();
  assert.equal(env.clipboardWrites.length, 1);
  assert.match(env.clipboardWrites[0], /^@[a-z]+\{/);
}

console.log('Verified assets/js/publications.js URL sync, dynamic counts, year-nav sync, diacritic search, and .bib export against built 4-publications.html');
