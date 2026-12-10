'use strict';

// Behavioral regression test for assets/js/news.js against the real built
// _site/3-news.html and _site/index.html category cross-links.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const rootDir = path.resolve(__dirname, '..');
const siteDir = process.argv[2] ? path.resolve(process.argv[2]) : path.join(rootDir, '_site');
const newsHtmlPath = path.join(siteDir, '3-news.html');
const homeHtmlPath = path.join(siteDir, 'index.html');
const scriptPath = path.join(siteDir, 'assets/js/news.js');

assert.ok(fs.existsSync(newsHtmlPath), `Built HTML missing: ${newsHtmlPath}`);
assert.ok(fs.existsSync(homeHtmlPath), `Built HTML missing: ${homeHtmlPath}`);
assert.ok(fs.existsSync(scriptPath), `Built script missing: ${scriptPath}`);

const newsApi = require(scriptPath);
const newsHtml = fs.readFileSync(newsHtmlPath, 'utf8');
const homeHtml = fs.readFileSync(homeHtmlPath, 'utf8');

function decodeHtmlEntities(str) {
  return String(str)
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'");
}

function parseAttr(tag, name) {
  const re = new RegExp(`\\b${name}="([^"]*)"`, 'i');
  const m = tag.match(re);
  return m ? decodeHtmlEntities(m[1]) : '';
}

function createElement(tag, attrs = {}, text = '') {
  const listeners = {};
  const classes = new Set((attrs.class || '').split(/\s+/).filter(Boolean));
  return {
    nodeType: 1,
    tagName: tag.toUpperCase(),
    id: attrs.id || '',
    attrs: { ...attrs },
    hidden: Boolean(attrs.hidden),
    focused: false,
    children: [],
    _text: text,
    classList: {
      contains: (c) => classes.has(c),
      add: (c) => classes.add(c),
      remove: (c) => classes.delete(c),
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
      return child;
    },
    addEventListener(type, fn) {
      (listeners[type] ||= []).push(fn);
    },
    dispatchEvent(type) {
      (listeners[type] || []).forEach((fn) => fn({ target: this }));
    },
    click() {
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
}

function matches(el, sel) {
  if (sel === '.news-filter-btn') return el.classList.contains('news-filter-btn');
  if (sel === '.news-filter-label') return el.classList.contains('news-filter-label');
  if (sel === '.news-filter-count') return el.classList.contains('news-filter-count');
  if (sel === '.news-tile') return el.classList.contains('news-tile');
  if (sel === '.news-tile:not([hidden])') return el.classList.contains('news-tile') && !el.hidden;
  throw new Error(`Unsupported mock selector in test/news_js_test.js: ${sel}`);
}

function buildDomFromBuiltHtml(initialSearch = '', initialHash = '', opts = {}) {
  assert.match(
    newsHtml,
    /<section\b[^>]*\bid="two"[^>]*\bclass="[^"]*\bnews-tiles\b/,
    'Built 3-news.html must render <section id="two" class="... news-tiles ...">'
  );

  const root = createElement('body');
  const byId = {};
  const register = (el) => {
    if (el.id) byId[el.id] = el;
    return el;
  };

  const controls = register(createElement('div', { id: 'news-controls', class: 'news-controls', hidden: true }));
  const btnRe = /<button[^>]*class="[^"]*news-filter-btn[^"]*"[^>]*>([\s\S]*?)<\/button>/g;
  let m;
  while ((m = btnRe.exec(newsHtml)) !== null) {
    const tag = m[0];
    const inner = m[1];
    const btn = createElement('button', {
      class: 'news-filter-btn',
      'data-filter': parseAttr(tag, 'data-filter'),
      'aria-pressed': parseAttr(tag, 'aria-pressed'),
    });
    const labelMatch = inner.match(/<span class="news-filter-label">([\s\S]*?)<\/span>/);
    const labelText = decodeHtmlEntities((labelMatch ? labelMatch[1] : inner).replace(/<[^>]+>/g, '')).trim();
    btn.appendChild(createElement('span', { class: 'news-filter-label' }, labelText));
    btn.appendChild(createElement('span', { class: 'news-filter-count' }, ''));
    controls.appendChild(btn);
  }
  const resetBtn = register(createElement('button', { id: 'news-reset-filters', hidden: true }, 'Show all'));
  const statusEl = register(createElement('p', { id: 'news-filter-status' }, ''));
  const emptyStateEl = register(createElement('p', { id: 'news-empty-state', hidden: true }, 'No posts match the selected category.'));
  controls.appendChild(resetBtn);
  controls.appendChild(statusEl);
  root.appendChild(controls);
  root.appendChild(emptyStateEl);

  const tilesSection = register(createElement('section', { id: 'two', class: 'tiles news-tiles' }));
  const corpusCounts = { all: 0 };
  if (!opts.emptyTiles) {
    const tileRe = /<article\b([^>]*class="[^"]*news-tile[^"]*"[^>]*)>/g;
    while ((m = tileRe.exec(newsHtml)) !== null) {
      const attrsStr = m[1];
      const kind = parseAttr(attrsStr, 'data-kind') || 'news';
      const tileEl = createElement('article', {
        class: 'news-tile',
        'data-kind': kind,
      });
      corpusCounts.all += 1;
      corpusCounts[kind] = (corpusCounts[kind] || 0) + 1;
      tilesSection.appendChild(tileEl);
    }
  }
  root.appendChild(tilesSection);

  const replaceCalls = [];
  const winListeners = {};
  const locationObj = {
    pathname: '/3-news.html',
    search: initialSearch,
    hash: initialHash,
  };

  const doc = {
    body: root,
    getElementById: (id) => byId[id] || null,
    querySelectorAll: (sel) => root.querySelectorAll(sel),
  };

  const win = {
    document: doc,
    location: locationObj,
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
    addEventListener: (type, fn) => {
      (winListeners[type] ||= []).push(fn);
    },
    dispatchEvent: (type) => {
      (winListeners[type] || []).forEach((fn) => fn({ type }));
    },
  };

  return {
    window: win,
    document: doc,
    win,
    doc,
    controls,
    resetBtn,
    statusEl,
    emptyStateEl,
    tilesSection,
    replaceCalls,
    corpusCounts,
  };
}

// 1. Default unfiltered initialization reveals controls and computes dynamic counts without mutating URL
{
  const env = buildDomFromBuiltHtml('', '');
  const ctrl = newsApi.initNews(env);
  const total = env.corpusCounts.all;

  assert.ok(total >= 18, `expected >= 18 posts on 3-news.html, got ${total}`);
  assert.ok((env.corpusCounts.article || 0) >= 3, 'expected >= 3 research articles');
  assert.ok((env.corpusCounts.tutorial || 0) >= 2, 'expected >= 2 tutorials');
  assert.ok((env.corpusCounts.news || 0) >= 13, 'expected >= 13 group news posts');
  assert.equal(env.controls.hidden, false, '#news-controls must be revealed after init');
  assert.equal(ctrl.initialState.activeCategory, 'all');
  assert.equal(ctrl.initialState.shown, total);
  assert.equal(env.statusEl.textContent, `Showing ${total} of ${total} posts.`);
  assert.equal(env.resetBtn.hidden, true);
  assert.equal(env.emptyStateEl.hidden, true);
  assert.equal(env.tilesSection.hidden, false);
  assert.equal(env.tilesSection.classList.contains('is-filtered'), false);
  assert.equal(env.replaceCalls.length, 0, 'initial load must not mutate URL');

  const buttons = env.controls.querySelectorAll('.news-filter-btn');
  for (const btn of buttons) {
    const cat = btn.getAttribute('data-filter');
    assert.equal(btn.querySelector('.news-filter-count').textContent, `(${env.corpusCounts[cat] || 0})`);
    assert.equal(btn.getAttribute('aria-pressed'), cat === 'all' ? 'true' : 'false');
  }
}

// 2. ?category=article initializes filtered view cleanly and preserves unrelated params & hash
{
  const env = buildDomFromBuiltHtml('?category=article&utm_source=home', '#two');
  const ctrl = newsApi.initNews(env);
  const total = env.corpusCounts.all;
  const articleCount = env.corpusCounts.article;

  assert.equal(ctrl.initialState.activeCategory, 'article');
  assert.equal(ctrl.initialState.shown, articleCount);
  assert.equal(env.doc.querySelectorAll('.news-tile:not([hidden])').length, articleCount);
  assert.equal(env.tilesSection.classList.contains('is-filtered'), true);
  assert.equal(env.resetBtn.hidden, false);
  assert.equal(env.statusEl.textContent, `Showing ${articleCount} of ${total} posts (category: Research Articles).`);
  assert.equal(env.replaceCalls.length, 0);

  // Switch to Tutorials -> updates URL cleanly preserving utm_source and #two
  const tutorialBtn = env.controls.querySelectorAll('.news-filter-btn').find((b) => b.getAttribute('data-filter') === 'tutorial');
  tutorialBtn.click();
  assert.equal(ctrl.getState().activeCategory, 'tutorial');
  assert.equal(env.doc.querySelectorAll('.news-tile:not([hidden])').length, env.corpusCounts.tutorial);
  assert.equal(env.statusEl.textContent, `Showing ${env.corpusCounts.tutorial} of ${total} posts (category: Tutorials).`);
  assert.equal(env.replaceCalls.length, 1);
  assert.equal(env.replaceCalls[0], '/3-news.html?category=tutorial&utm_source=home#two');

  // External/hash-entry popstate syncs category without emitting another replaceState
  env.win.location.search = '?category=news&utm_source=home';
  env.win.location.hash = '';
  env.win.dispatchEvent('popstate');
  assert.equal(ctrl.getState().activeCategory, 'news');
  assert.equal(env.doc.querySelectorAll('.news-tile:not([hidden])').length, env.corpusCounts.news);
  assert.equal(env.replaceCalls.length, 1);

  // Reset button clears category while preserving utm_source and returns focus to All button
  env.resetBtn.click();
  assert.equal(ctrl.getState().activeCategory, 'all');
  assert.equal(env.doc.querySelectorAll('.news-tile:not([hidden])').length, total);
  assert.equal(env.tilesSection.classList.contains('is-filtered'), false);
  assert.equal(env.resetBtn.hidden, true);
  assert.equal(env.win.location.search, '?utm_source=home');
  assert.equal(env.controls.querySelectorAll('.news-filter-btn')[0].focused, true);
}

// 3. Unknown or blank ?category= degrades cleanly to 'all'; case-insensitive valid category resolves cleanly
{
  const unknownEnv = buildDomFromBuiltHtml('?category=nonexistent', '');
  const unknownCtrl = newsApi.initNews(unknownEnv);
  assert.equal(unknownCtrl.initialState.activeCategory, 'all');
  assert.equal(unknownCtrl.initialState.shown, unknownEnv.corpusCounts.all);

  const upperEnv = buildDomFromBuiltHtml('?category=TUTORIAL', '');
  const upperCtrl = newsApi.initNews(upperEnv);
  assert.equal(upperCtrl.initialState.activeCategory, 'tutorial');
  assert.equal(upperCtrl.initialState.shown, upperEnv.corpusCounts.tutorial);
}

// 4. Empty state toggles cleanly when zero posts match
{
  const emptyEnv = buildDomFromBuiltHtml('?category=article', '', { emptyTiles: true });
  const emptyCtrl = newsApi.initNews(emptyEnv);
  assert.equal(emptyCtrl.initialState.shown, 0);
  assert.equal(emptyEnv.emptyStateEl.hidden, false);
  assert.equal(emptyEnv.tilesSection.hidden, true);
}

// 5. Controls remain hidden if initialization fails midway (graceful degradation)
{
  const failEnv = buildDomFromBuiltHtml('', '');
  failEnv.controls.querySelectorAll = () => { throw new Error('simulated init error'); };
  assert.throws(() => newsApi.initNews(failEnv), /simulated init error/);
  assert.equal(failEnv.controls.hidden, true, '#news-controls must stay hidden on init failure');
}

// 6. End-to-end Homepage cross-links: every /3-news.html?category=... link in built index.html works
{
  const links = [];
  const re = /href="[^"]*\/3-news\.html(\?category=[^"]+)"/g;
  let m;
  while ((m = re.exec(homeHtml)) !== null) {
    links.push(decodeHtmlEntities(m[1]));
  }
  assert.ok(links.length >= 2, `expected >= 2 category cross-links from index.html to 3-news.html, found ${links.length}`);
  for (const search of links) {
    const env = buildDomFromBuiltHtml(search, '');
    const ctrl = newsApi.initNews(env);
    assert.notEqual(ctrl.initialState.activeCategory, 'all', `cross-link ${search} must resolve to a specific category`);
    assert.ok(ctrl.initialState.shown >= 1, `cross-link ${search} returned 0 posts in assets/js/news.js`);
  }
}

console.log('Verified assets/js/news.js category filtering, URL sync, popstate, empty state, graceful degradation, and index.html cross-links');
