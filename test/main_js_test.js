'use strict';

// Behavioral regression test for vanilla assets/js/main.js against real built HTML hooks.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const rootDir = path.resolve(__dirname, '..');
const siteDir = process.argv[2] ? path.resolve(process.argv[2]) : path.join(rootDir, '_site');
const scriptPath = path.join(siteDir, 'assets/js/main.js');
const homeHtmlPath = path.join(siteDir, 'index.html');
const teachingHtmlPath = path.join(siteDir, 'teaching/index.html');

assert.ok(fs.existsSync(scriptPath), `Built script missing: ${scriptPath}`);
assert.ok(fs.existsSync(homeHtmlPath), `Built homepage missing: ${homeHtmlPath}`);
assert.ok(fs.existsSync(teachingHtmlPath), `Built teaching page missing: ${teachingHtmlPath}`);

// Verify built assets/js/main.js source has zero legacy jQuery / skel / $( runtime references.
const scriptSource = fs.readFileSync(scriptPath, 'utf8');
assert.doesNotMatch(scriptSource, /\bjQuery\b|\bskel\.|\$\(/, 'Built assets/js/main.js must not reference jQuery, skel, or $(');

const mainApi = require(scriptPath);
const homeHtml = fs.readFileSync(homeHtmlPath, 'utf8');
const teachingHtml = fs.readFileSync(teachingHtmlPath, 'utf8');

// Verify real built HTML contains the exact DOM contracts main.js relies on.
assert.match(homeHtml, /<a\b[^>]*class="[^"]*\bskip-link\b[^"]*"/);
assert.match(homeHtml, /<div\b[^>]*id="wrapper"/);
assert.match(homeHtml, /<header\b[^>]*id="header"[^>]*class="[^"]*\balt\b/);
assert.match(homeHtml, /<button\b[^>]*class="[^"]*\bmenu-toggle\b[^"]*"[^>]*aria-expanded="false"/);
assert.match(homeHtml, /<nav\b[^>]*id="menu"/);
assert.match(homeHtml, /<section\b[^>]*id="banner"[^>]*class="[^"]*\bmajor\b/);
assert.match(
  homeHtml,
  /<section\b[^>]*class="[^"]*\btiles\b[^"]*"[^>]*>[\s\S]*?<article\b[^>]*>[\s\S]*?<span\b[^>]*class="[^"]*\bimage\b[^"]*"[^>]*>[\s\S]*?<img\b/,
  'Built index.html must preserve .tiles > article > .image > img structure'
);
assert.match(teachingHtml, /<section\b[^>]*class="[^"]*\bspotlights\b/);

// Verify any .scrolly fragment links in built HTML point to an existing id="..." on that page.
for (const [label, html] of [['index.html', homeHtml], ['teaching/index.html', teachingHtml]]) {
  const scrollyRe = /<a\b[^>]*class="[^"]*\bscrolly\b[^"]*"[^>]*href="#([^"]+)"/g;
  let m;
  while ((m = scrollyRe.exec(html)) !== null) {
    const id = m[1];
    assert.ok(
      new RegExp(`\\bid="${id.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}"`).test(html),
      `${label}: .scrolly target #${id} must exist on the page`
    );
  }
}

function createMockEnv(options = {}) {
  let activeElement = null;
  let nextTimerId = 1;
  let nextRafId = 1;
  const timers = new Map();
  const rafQueue = new Map();
  const canceledRafs = [];
  const docListeners = {};
  const winListeners = {};
  const scrollCalls = [];
  const observers = [];
  const mqlRegistry = {};

  function createMql(query) {
    if (!mqlRegistry[query]) {
      const listeners = [];
      mqlRegistry[query] = {
        media: query,
        matches: Boolean(options.media && options.media[query]),
        addEventListener(type, fn) {
          if (type === 'change') listeners.push(fn);
        },
        removeEventListener(type, fn) {
          const idx = listeners.indexOf(fn);
          if (idx >= 0) listeners.splice(idx, 1);
        },
        setMatches(val) {
          this.matches = Boolean(val);
          listeners.slice().forEach((fn) => fn({ matches: this.matches, media: query }));
        },
      };
    }
    return mqlRegistry[query];
  }

  function createNode(tag, attrs = {}, text = '') {
    const listeners = {};
    const classes = new Set((attrs.class || '').split(/\s+/).filter(Boolean));
    const el = {
      nodeType: 1,
      tagName: tag.toUpperCase(),
      id: attrs.id || '',
      attrs: { ...attrs },
      style: {},
      hidden: Boolean(attrs.hidden),
      disabled: Boolean(attrs.disabled),
      inert: false,
      parentElement: null,
      parentNode: null,
      children: [],
      get childNodes() {
        return this.children;
      },
      _text: text,
      _rect: { top: 0, bottom: 500, height: 500, width: 1200 },
      offsetTop: 0,
      offsetHeight: 0,
      focusCalls: [],
      get className() {
        return Array.from(classes).join(' ');
      },
      set className(val) {
        classes.clear();
        String(val || '').split(/\s+/).filter(Boolean).forEach((c) => classes.add(c));
      },
      classList: {
        contains: (c) => classes.has(c),
        add: (c) => classes.add(c),
        remove: (c) => classes.delete(c),
      },
      get textContent() {
        return this._text;
      },
      set textContent(v) {
        this._text = String(v);
      },
      hasAttribute(k) {
        if (k === 'id') return Boolean(this.id);
        if (k === 'class') return classes.size > 0;
        return Object.prototype.hasOwnProperty.call(this.attrs, k);
      },
      getAttribute(k) {
        if (k === 'id') return this.id || null;
        if (k === 'class') return this.className || null;
        return Object.prototype.hasOwnProperty.call(this.attrs, k) ? this.attrs[k] : null;
      },
      setAttribute(k, v) {
        const s = String(v);
        if (k === 'aria-hidden' && s === 'true') {
          assert.equal(
            this.contains(activeElement),
            false,
            `WAI-ARIA violation: aria-hidden="true" set on <${this.tagName.toLowerCase()}#${this.id}> while descendant <${activeElement && activeElement.tagName}> holds focus`
          );
        }
        if (k === 'id') this.id = s;
        else if (k === 'class') this.className = s;
        else this.attrs[k] = s;
      },
      removeAttribute(k) {
        delete this.attrs[k];
      },
      appendChild(child) {
        if (child.parentElement) {
          const prevKids = child.parentElement.children;
          const idx = prevKids.indexOf(child);
          if (idx >= 0) prevKids.splice(idx, 1);
        }
        child.parentElement = this;
        child.parentNode = this;
        this.children.push(child);
        return child;
      },
      contains(target) {
        let cur = target;
        while (cur) {
          if (cur === this) return true;
          cur = cur.parentElement;
        }
        return false;
      },
      focus(focusOpts) {
        this.focusCalls.push(focusOpts || null);
        const prev = activeElement;
        activeElement = this;
        if (prev && prev !== this && prev._listeners && prev._listeners.blur) {
          prev._listeners.blur.slice().forEach((fn) => fn({ type: 'blur', target: prev }));
        }
      },
      blur() {
        if (activeElement === this) {
          activeElement = null;
          if (listeners.blur) {
            listeners.blur.slice().forEach((fn) => fn({ type: 'blur', target: this }));
          }
        }
      },
      getBoundingClientRect() {
        return { ...this._rect };
      },
      getClientRects() {
        if (this.hidden || this.style.display === 'none') return [];
        let cur = this.parentElement;
        while (cur) {
          if (cur.hidden || cur.style.display === 'none') return [];
          cur = cur.parentElement;
        }
        return [this._rect];
      },
      addEventListener(type, fn) {
        (listeners[type] ||= []).push(fn);
      },
      removeEventListener(type, fn) {
        const arr = listeners[type];
        if (!arr) return;
        const idx = arr.indexOf(fn);
        if (idx >= 0) arr.splice(idx, 1);
      },
      dispatchEvent(type, extra = {}) {
        const evt = {
          type,
          target: extra.target || this,
          defaultPrevented: false,
          propagationStopped: false,
          preventDefault() { this.defaultPrevented = true; },
          stopPropagation() { this.propagationStopped = true; },
          ...extra,
        };
        let cur = this;
        while (cur && !evt.propagationStopped) {
          const fns = (cur._listeners && cur._listeners[type]) || [];
          fns.slice().forEach((fn) => fn(evt));
          cur = cur.parentElement;
        }
        return evt;
      },
      _listeners: listeners,
      querySelector(sel) {
        return this.querySelectorAll(sel)[0] || null;
      },
      querySelectorAll(sel) {
        const selectors = sel.split(',').map((s) => s.trim()).filter(Boolean);
        const results = [];
        const walk = (node) => {
          for (const ch of node.children) {
            if (selectors.some((part) => matchesSelector(ch, part))) {
              results.push(ch);
            }
            walk(ch);
          }
        };
        walk(this);
        return results;
      },
    };
    return el;
  }

  function matchesSelector(el, sel) {
    if (sel === 'button.close') return el.tagName === 'BUTTON' && el.classList.contains('close');
    if (sel === '.skip-link') return el.classList.contains('skip-link');
    if (sel === '.scrolly') return el.classList.contains('scrolly');
    if (sel === '#header .menu-toggle') {
      return el.classList.contains('menu-toggle') && Boolean(hasAncestorId(el, 'header'));
    }
    if (sel === '#header a[href="#menu"]') {
      return el.tagName === 'A' && el.getAttribute('href') === '#menu' && Boolean(hasAncestorId(el, 'header'));
    }
    if (sel === '.tiles > article > .image > img[data-position]') {
      return el.tagName === 'IMG'
        && el.getAttribute('data-position') !== null
        && el.parentElement && el.parentElement.classList.contains('image')
        && el.parentElement.parentElement && el.parentElement.parentElement.tagName === 'ARTICLE'
        && el.parentElement.parentElement.parentElement && el.parentElement.parentElement.parentElement.classList.contains('tiles');
    }
    if (sel === '.spotlights a.image[href^="#"]') {
      const href = el.getAttribute('href') || '';
      return el.tagName === 'A'
        && el.classList.contains('image')
        && href.startsWith('#')
        && Boolean(hasAncestorClass(el, 'spotlights'));
    }
    if (sel === 'a[href]') return el.tagName === 'A' && el.getAttribute('href') !== null;
    if (sel === 'button:not([disabled])') return el.tagName === 'BUTTON' && !el.disabled;
    if (sel === 'input:not([disabled])') return el.tagName === 'INPUT' && !el.disabled;
    if (sel === 'select:not([disabled])') return el.tagName === 'SELECT' && !el.disabled;
    if (sel === 'textarea:not([disabled])') return el.tagName === 'TEXTAREA' && !el.disabled;
    if (sel === '[tabindex]:not([tabindex="-1"])') {
      const ti = el.getAttribute('tabindex');
      return ti !== null && ti !== '-1';
    }
    throw new Error(`Unsupported mock selector in test/main_js_test.js: ${sel}`);
  }

  function hasAncestorId(el, id) {
    let cur = el.parentElement;
    while (cur) {
      if (cur.id === id) return true;
      cur = cur.parentElement;
    }
    return false;
  }

  function hasAncestorClass(el, cls) {
    let cur = el.parentElement;
    while (cur) {
      if (cur.classList.contains(cls)) return true;
      cur = cur.parentElement;
    }
    return false;
  }

  const body = createNode('body');
  const doc = {
    body,
    get activeElement() {
      return activeElement;
    },
    set activeElement(v) {
      activeElement = v;
    },
    createElement: (tag) => createNode(tag),
    getElementById(id) {
      let found = null;
      const walk = (node) => {
        for (const ch of node.children) {
          if (ch.id === id) {
            found = ch;
            return;
          }
          walk(ch);
          if (found) return;
        }
      };
      walk(body);
      return found;
    },
    querySelectorAll: (sel) => body.querySelectorAll(sel),
    addEventListener(type, fn) {
      (docListeners[type] ||= []).push(fn);
    },
    dispatchKeydown(keyProps) {
      const evt = {
        type: 'keydown',
        defaultPrevented: false,
        preventDefault() { this.defaultPrevented = true; },
        ...keyProps,
      };
      (docListeners.keydown || []).slice().forEach((fn) => fn(evt));
      return evt;
    },
  };

  function fakeSetTimeout(fn, delay) {
    const id = nextTimerId++;
    timers.set(id, { fn, delay });
    return id;
  }

  function fakeClearTimeout(id) {
    timers.delete(id);
  }

  function flushTimers(maxDelay = Infinity) {
    for (const [id, entry] of Array.from(timers.entries())) {
      if (entry.delay <= maxDelay) {
        timers.delete(id);
        entry.fn();
      }
    }
  }

  function fakeRaf(fn) {
    const id = nextRafId++;
    rafQueue.set(id, fn);
    return id;
  }

  function fakeCancelRaf(id) {
    if (rafQueue.delete(id)) {
      canceledRafs.push(id);
    }
  }

  function flushAnimationFrames() {
    const entries = Array.from(rafQueue.entries());
    rafQueue.clear();
    entries.forEach(([, fn]) => fn());
  }

  class MockIntersectionObserver {
    constructor(callback, ioOptions) {
      this.callback = callback;
      this.options = ioOptions;
      this.observed = [];
      this.disconnected = false;
      observers.push(this);
    }
    observe(target) {
      this.observed.push(target);
    }
    disconnect() {
      this.disconnected = true;
    }
    trigger(isIntersecting) {
      this.callback([{ isIntersecting, target: this.observed[0] || null }]);
    }
  }

  const win = {
    document: doc,
    location: {
      href: 'https://secquoia.github.io/',
      origin: 'https://secquoia.github.io',
      pathname: '/',
      search: '',
      hash: '',
    },
    scrollY: 0,
    matchMedia: createMql,
    setTimeout: fakeSetTimeout,
    clearTimeout: fakeClearTimeout,
    scrollTo(arg1, arg2) {
      scrollCalls.push(typeof arg1 === 'object' ? arg1 : { top: arg2, behavior: 'auto' });
    },
    getComputedStyle(el) {
      return {
        display: el.style.display || 'block',
        visibility: el.style.visibility || 'visible',
      };
    },
    addEventListener(type, fn) {
      (winListeners[type] ||= []).push(fn);
    },
    removeEventListener(type, fn) {
      const arr = winListeners[type];
      if (!arr) return;
      const idx = arr.indexOf(fn);
      if (idx >= 0) arr.splice(idx, 1);
    },
    dispatchEvent(type) {
      (winListeners[type] || []).slice().forEach((fn) => fn({ type }));
    },
  };

  if (options.useRaf !== false) {
    win.requestAnimationFrame = fakeRaf;
    win.cancelAnimationFrame = fakeCancelRaf;
  }

  if (options.useIntersectionObserver !== false) {
    win.IntersectionObserver = MockIntersectionObserver;
  }

  return {
    window: win,
    document: doc,
    win,
    doc,
    body,
    createNode,
    createMql,
    flushTimers,
    flushAnimationFrames,
    rafQueue,
    canceledRafs,
    timers,
    scrollCalls,
    observers,
  };
}

// 1. Accessible #menu modal: WAI-ARIA aria-hidden/focus ordering, lock guard, focus trap, Escape, close, links
{
  const env = createMockEnv();
  const skipLink = env.createNode('a', { class: 'skip-link', href: '#main' }, 'Skip to main content');
  const wrapper = env.createNode('div', { id: 'wrapper' });
  const header = env.createNode('header', { id: 'header', class: 'alt' });
  header._rect = { top: 0, bottom: 52, height: 52, width: 1200 };
  const nav = env.createNode('nav');
  const menuToggle = env.createNode('button', { type: 'button', class: 'menu-toggle', 'aria-expanded': 'false' }, 'Menu');
  nav.appendChild(menuToggle);
  header.appendChild(nav);

  const menu = env.createNode('nav', { id: 'menu', 'aria-label': 'Site menu' });
  const ul = env.createNode('ul', { class: 'links' });
  const li1 = env.createNode('li');
  const linkHome = env.createNode('a', { href: '/' }, 'Home');
  li1.appendChild(linkHome);
  const li2 = env.createNode('li');
  const linkResearch = env.createNode('a', { href: '/research/' }, 'Research');
  li2.appendChild(linkResearch);
  const li3 = env.createNode('li');
  const linkSameHash = env.createNode('a', { href: '/#launch' }, 'Launch');
  li3.appendChild(linkSameHash);
  const li4 = env.createNode('li');
  const linkNewTab = env.createNode('a', { href: 'https://github.com/SECQUOIA', target: '_blank' }, 'GitHub');
  li4.appendChild(linkNewTab);
  const liHidden = env.createNode('li', { hidden: true });
  const linkHidden = env.createNode('a', { href: '/hidden' }, 'Hidden');
  liHidden.appendChild(linkHidden);
  ul.appendChild(li1);
  ul.appendChild(li2);
  ul.appendChild(li3);
  ul.appendChild(li4);
  ul.appendChild(liHidden);
  menu.appendChild(ul);

  wrapper.appendChild(header);
  wrapper.appendChild(menu); // Matches _includes/header.html where #menu starts inside #wrapper
  env.body.appendChild(skipLink);
  env.body.appendChild(wrapper);

  const ctrl = mainApi.initMain(env);
  assert.ok(ctrl.menu, 'menu controller must initialize');
  assert.equal(menu.parentElement, env.body, '#menu must be moved onto <body> outside #wrapper');
  assert.equal(wrapper.contains(menu), false, '#wrapper must not contain #menu after init');
  assert.equal(menu.getAttribute('tabindex'), '-1', '#menu container carries tabindex="-1" for interim focus');
  assert.ok(ctrl.menu.menuInner.classList.contains('inner'), '#menu children must be wrapped in .inner');
  assert.equal(ctrl.menu.menuInner.contains(ul), true);
  assert.equal(ctrl.menu.closeButton.getAttribute('aria-label'), 'Close menu');
  assert.equal(menu.inert, true, 'closed #menu starts inert');
  assert.equal(menu.getAttribute('aria-hidden'), 'true', 'closed #menu starts aria-hidden="true"');

  // Focus menuToggle (inside #wrapper) and click it -> focus moves out of #wrapper BEFORE #wrapper gets aria-hidden="true"
  menuToggle.focus();
  const openEvt = menuToggle.dispatchEvent('click');
  assert.equal(openEvt.defaultPrevented, true);
  assert.equal(openEvt.propagationStopped, true);
  assert.equal(env.body.classList.contains('is-menu-visible'), true);
  assert.equal(menuToggle.getAttribute('aria-expanded'), 'true');
  assert.equal(env.doc.activeElement, menu, 'interim focus moves synchronously to #menu before #wrapper becomes aria-hidden');
  assert.equal(wrapper.inert, true);
  assert.equal(wrapper.getAttribute('aria-hidden'), 'true');
  assert.equal(skipLink.inert, true);
  assert.equal(skipLink.getAttribute('aria-hidden'), 'true');
  assert.equal(menu.inert, false);
  assert.equal(menu.getAttribute('aria-hidden'), null);

  // Rapid duplicate toggle within 350ms lock window is ignored
  menuToggle.dispatchEvent('click');
  assert.equal(env.body.classList.contains('is-menu-visible'), true, 'lock guard prevents immediate toggle flicker');

  // 50ms focus delay focuses first visible link (Home) when focus is still on interim #menu container
  env.flushTimers(50);
  assert.equal(env.doc.activeElement, linkHome, 'opening menu focuses first link');

  // Shift+Tab on first link wraps to Close button (skipping hidden link)
  const shiftTabEvt = env.doc.dispatchKeydown({ key: 'Tab', shiftKey: true });
  assert.equal(shiftTabEvt.defaultPrevented, true);
  assert.equal(env.doc.activeElement, ctrl.menu.closeButton, 'Shift+Tab wraps from first link to close button');

  // Tab on Close button wraps back to first link
  const tabEvt = env.doc.dispatchKeydown({ key: 'Tab', shiftKey: false });
  assert.equal(tabEvt.defaultPrevented, true);
  assert.equal(env.doc.activeElement, linkHome, 'Tab wraps from close button to first link');

  // Stray focus outside #menu gets pulled back into #menu on Tab
  env.doc.activeElement = skipLink;
  const pullEvt = env.doc.dispatchKeydown({ key: 'Tab', shiftKey: false });
  assert.equal(pullEvt.defaultPrevented, true);
  assert.equal(env.doc.activeElement, linkHome, 'Tab from outside #menu pulls focus inside');

  // Escape closes immediately even while 350ms lock timer is still pending, restoring focus to toggle BEFORE hiding #menu
  const escEvt = env.doc.dispatchKeydown({ key: 'Escape' });
  assert.equal(escEvt.defaultPrevented, true);
  assert.equal(env.body.classList.contains('is-menu-visible'), false);
  assert.equal(menuToggle.getAttribute('aria-expanded'), 'false');
  assert.equal(wrapper.inert, false);
  assert.equal(wrapper.getAttribute('aria-hidden'), null);
  assert.equal(skipLink.inert, false);
  assert.equal(skipLink.getAttribute('aria-hidden'), null);
  assert.equal(menu.inert, true);
  assert.equal(menu.getAttribute('aria-hidden'), 'true');
  assert.equal(env.doc.activeElement, menuToggle, 'Escape restores focus to menu toggle');

  // Fast Shift+Tab before 50ms focusTimer fires must NOT be clobbered by the timer
  menuToggle.focus();
  menuToggle.dispatchEvent('click');
  env.doc.dispatchKeydown({ key: 'Tab', shiftKey: true });
  assert.equal(env.doc.activeElement, ctrl.menu.closeButton, 'fast Shift+Tab from interim #menu lands on close button');
  env.flushTimers(50);
  assert.equal(env.doc.activeElement, ctrl.menu.closeButton, '50ms focus timer must not overwrite user-driven Tab focus');
  env.doc.dispatchKeydown({ key: 'Escape' });

  // Re-open and immediately hit Escape before 50ms focus timer fires -> timer must be canceled
  menuToggle.focus();
  menuToggle.dispatchEvent('click');
  env.doc.dispatchKeydown({ key: 'Escape' });
  env.flushTimers();
  assert.equal(env.doc.activeElement, menuToggle, 'canceled focus timer must not steal focus back into closed menu');

  // Clicking inside .inner (non-link) keeps menu open; clicking Close closes and restores focus
  menuToggle.focus();
  menuToggle.dispatchEvent('click');
  env.flushTimers();
  ctrl.menu.menuInner.dispatchEvent('click');
  assert.equal(env.body.classList.contains('is-menu-visible'), true, 'clicking .inner background keeps menu open');
  ctrl.menu.closeButton.focus();
  ctrl.menu.closeButton.dispatchEvent('click');
  assert.equal(env.body.classList.contains('is-menu-visible'), false);
  assert.equal(env.doc.activeElement, menuToggle, 'close button restores focus to trigger');

  // Clicking backdrop (#menu) closes after lock expires and restores focus
  menuToggle.focus();
  menuToggle.dispatchEvent('click');
  env.flushTimers();
  assert.equal(env.body.classList.contains('is-menu-visible'), true);
  menu.dispatchEvent('click');
  assert.equal(env.body.classList.contains('is-menu-visible'), false);
  assert.equal(env.doc.activeElement, menuToggle, 'backdrop click restores focus');
  env.flushTimers();

  // Clicking cross-page link inside .inner: Ctrl+click keeps menu open; normal click closes and blurs link (never strands focus inside aria-hidden #menu)
  menuToggle.focus();
  menuToggle.dispatchEvent('click');
  env.flushTimers();
  assert.equal(env.body.classList.contains('is-menu-visible'), true);
  linkResearch.focus();
  linkResearch.dispatchEvent('click', { ctrlKey: true });
  assert.equal(env.body.classList.contains('is-menu-visible'), true, 'Ctrl+click on menu link keeps menu open');
  const navEvt = linkResearch.dispatchEvent('click');
  assert.equal(navEvt.defaultPrevented, false, 'normal click on menu link allows navigation');
  assert.equal(env.body.classList.contains('is-menu-visible'), false, 'normal click on menu link closes menu');
  assert.equal(menu.contains(env.doc.activeElement), false, 'closed aria-hidden #menu must not retain focus after cross-page link click');
  assert.equal(env.doc.activeElement, null, 'cross-page link click blurs focus out of #menu without yanking back to trigger');
  env.flushTimers();

  // Clicking same-page #hash link or target="_blank" link closes menu and restores focus to trigger
  menuToggle.focus();
  menuToggle.dispatchEvent('click');
  env.flushTimers();
  linkSameHash.focus();
  linkSameHash.dispatchEvent('click');
  assert.equal(env.body.classList.contains('is-menu-visible'), false);
  assert.equal(env.doc.activeElement, menuToggle, 'same-page #hash menu link restores focus to trigger');
  env.flushTimers();

  menuToggle.focus();
  menuToggle.dispatchEvent('click');
  env.flushTimers();
  linkNewTab.focus();
  linkNewTab.dispatchEvent('click');
  assert.equal(env.body.classList.contains('is-menu-visible'), false);
  assert.equal(env.doc.activeElement, menuToggle, 'target="_blank" menu link restores focus to trigger');
  env.flushTimers();

  // Clicking body outside menu restores focus to trigger when focus was inside #menu (never strands focus inside aria-hidden #menu)
  menuToggle.focus();
  menuToggle.dispatchEvent('click');
  env.flushTimers();
  assert.equal(env.body.classList.contains('is-menu-visible'), true);
  linkHome.focus();
  env.body.dispatchEvent('click');
  assert.equal(env.body.classList.contains('is-menu-visible'), false);
  assert.equal(menu.contains(env.doc.activeElement), false, 'closed #menu must never retain focus after body click-outside');
  assert.equal(env.doc.activeElement, menuToggle, 'body click-outside restores focus to trigger when focus was in #menu');
}

// 2. Header .alt / .reveal transitions (IntersectionObserver + resize + scroll fallback + non-alt page)
{
  const env = createMockEnv({ useIntersectionObserver: true });
  const header = env.createNode('header', { id: 'header', class: 'alt' });
  header._rect = { top: 0, bottom: 52, height: 52, width: 1200 };
  const banner = env.createNode('section', { id: 'banner', class: 'major' });
  env.body.appendChild(header);
  env.body.appendChild(banner);

  const ctrl = mainApi.initMain(env);
  assert.equal(ctrl.headerReveal.mode, 'IntersectionObserver');
  assert.equal(env.observers.length, 1);
  assert.equal(env.observers[0].options.rootMargin, '-62px 0px 0px 0px');
  assert.equal(header.classList.contains('alt'), true);
  assert.equal(header.classList.contains('reveal'), false);

  // Scroll past banner -> leaves intersection
  env.observers[0].trigger(false);
  assert.equal(header.classList.contains('alt'), false);
  assert.equal(header.classList.contains('reveal'), true);

  // Scroll back to banner -> enters intersection
  env.observers[0].trigger(true);
  assert.equal(header.classList.contains('alt'), true);

  // Resize shrinks header height (e.g. mobile breakpoint) -> recreates observer & disconnects old one
  header._rect.height = 44;
  env.win.dispatchEvent('resize');
  assert.equal(env.observers[0].disconnected, true, 'old observer must be disconnected on header height change');
  assert.equal(env.observers.length, 2);
  assert.equal(env.observers[1].options.rootMargin, '-54px 0px 0px 0px');
}

{
  // Scroll fallback when IntersectionObserver is unavailable
  const env = createMockEnv({ useIntersectionObserver: false });
  const header = env.createNode('header', { id: 'header', class: 'alt' });
  header._rect = { top: 0, bottom: 52, height: 52, width: 1200 };
  const banner = env.createNode('section', { id: 'banner', class: 'major' });
  banner._rect = { top: 0, bottom: 400, height: 400, width: 1200 };
  env.body.appendChild(header);
  env.body.appendChild(banner);

  const ctrl = mainApi.initMain(env);
  assert.equal(ctrl.headerReveal.mode, 'scroll');
  assert.equal(header.classList.contains('alt'), true);

  banner._rect.bottom = 50; // <= 52 + 10
  env.win.dispatchEvent('scroll');
  assert.equal(header.classList.contains('alt'), false);
  assert.equal(header.classList.contains('reveal'), true);

  banner._rect.bottom = 200;
  env.win.dispatchEvent('scroll');
  assert.equal(header.classList.contains('alt'), true);
}

{
  // Subpages without header.alt do not initialize headerReveal
  const env = createMockEnv();
  const header = env.createNode('header', { id: 'header' });
  const banner = env.createNode('section', { id: 'banner', class: 'style1' });
  env.body.appendChild(header);
  env.body.appendChild(banner);

  const ctrl = mainApi.initMain(env);
  assert.equal(ctrl.headerReveal, null);
  assert.equal(env.observers.length, 0);
}

// 3. .scrolly smooth scroll with header offset, prefers-reduced-motion, and WCAG 2.4.3 focus transfer
{
  const env = createMockEnv();
  const header = env.createNode('header', { id: 'header' });
  header._rect = { top: 0, bottom: 52, height: 52, width: 1200 };
  const link = env.createNode('a', { class: 'scrolly', href: '#launch' }, 'Explore');
  const mainLink = env.createNode('a', { class: 'scrolly', href: '#main' }, 'Skip');
  const missingLink = env.createNode('a', { class: 'scrolly', href: '#does-not-exist' }, 'Missing');
  const target = env.createNode('section', { id: 'launch' });
  target._rect = { top: 650, bottom: 1000, height: 350, width: 1200 };
  const mainTarget = env.createNode('main', { id: 'main', tabindex: '-1' });
  mainTarget._rect = { top: 200, bottom: 600, height: 400, width: 1200 };
  env.body.appendChild(header);
  env.body.appendChild(link);
  env.body.appendChild(mainLink);
  env.body.appendChild(missingLink);
  env.body.appendChild(mainTarget);
  env.body.appendChild(target);

  mainApi.initMain(env);
  env.win.scrollY = 100;

  // Normal click scrolls smoothly to (650 + 100) - (52 - 2) = 700 and focuses target with preventScroll
  const evt1 = link.dispatchEvent('click');
  assert.equal(evt1.defaultPrevented, true);
  assert.deepEqual(env.scrollCalls[0], { top: 700, behavior: 'smooth' });
  assert.equal(env.doc.activeElement, target, '.scrolly transfers focus to scrolled target');
  assert.deepEqual(target.focusCalls[0], { preventScroll: true });
  assert.equal(target.getAttribute('tabindex'), '-1', 'temporary tabindex="-1" applied to non-focusable target');

  // Blurring target removes temporary tabindex="-1", while existing tabindex="-1" on #main is preserved
  target.blur();
  assert.equal(target.getAttribute('tabindex'), null, 'temporary tabindex removed on blur');

  mainLink.dispatchEvent('click');
  assert.equal(env.doc.activeElement, mainTarget);
  mainTarget.blur();
  assert.equal(mainTarget.getAttribute('tabindex'), '-1', 'pre-existing tabindex="-1" on target must be preserved');

  // Reduced motion switches behavior to 'auto'
  env.createMql('(prefers-reduced-motion: reduce)').setMatches(true);
  link.dispatchEvent('click');
  assert.deepEqual(env.scrollCalls[2], { top: 700, behavior: 'auto' });

  // Modified click is ignored
  const modEvt = link.dispatchEvent('click', { metaKey: true });
  assert.equal(modEvt.defaultPrevented, false);
  assert.equal(env.scrollCalls.length, 3);

  // Missing target ID does not preventDefault or scroll
  const missEvt = missingLink.dispatchEvent('click');
  assert.equal(missEvt.defaultPrevented, false);
  assert.equal(env.scrollCalls.length, 3);
}

// 4. Banner parallax: RAF coalescing/cancellation, reduced motion, medium breakpoint, and touch pointer
{
  const env = createMockEnv({ useRaf: true });
  const banner = env.createNode('section', { id: 'banner', class: 'major' });
  banner.offsetTop = 0;
  env.body.appendChild(banner);

  const ctrl = mainApi.initMain(env);
  assert.equal(ctrl.parallax.isActive(), true);
  assert.equal(banner.style.backgroundPosition, 'center 0px');

  // Multiple rapid scroll events coalesce into a single pending RAF callback
  env.win.scrollY = 120;
  env.win.dispatchEvent('scroll');
  env.win.scrollY = 200;
  env.win.dispatchEvent('scroll');
  assert.equal(env.rafQueue.size, 1, 'rapid scroll events must coalesce into 1 pending RAF');
  assert.equal(banner.style.backgroundPosition, 'center 0px', 'position updates on RAF flush');
  env.flushAnimationFrames();
  assert.equal(banner.style.backgroundPosition, 'center -55px');

  // Queuing a RAF and disabling via narrow viewport cancels the pending RAF and resets backgroundPosition
  env.win.scrollY = 400;
  env.win.dispatchEvent('scroll');
  assert.equal(env.rafQueue.size, 1);
  env.createMql('(max-width: 980px)').setMatches(true);
  assert.equal(ctrl.parallax.isActive(), false);
  assert.equal(env.rafQueue.size, 0, 'pending RAF must be canceled when parallax disables');
  assert.equal(env.canceledRafs.length, 1);
  assert.equal(banner.style.backgroundPosition, '');

  // Returning to desktop re-enables parallax
  env.createMql('(max-width: 980px)').setMatches(false);
  assert.equal(ctrl.parallax.isActive(), true);
  assert.equal(banner.style.backgroundPosition, 'center -110px');

  // Touch-primary pointer ((hover: none) and (pointer: coarse)) disables parallax
  env.createMql('(hover: none) and (pointer: coarse)').setMatches(true);
  assert.equal(ctrl.parallax.isActive(), false);
  assert.equal(banner.style.backgroundPosition, '');
  env.createMql('(hover: none) and (pointer: coarse)').setMatches(false);
  assert.equal(ctrl.parallax.isActive(), true);

  // Reduced motion disables parallax
  env.createMql('(prefers-reduced-motion: reduce)').setMatches(true);
  assert.equal(ctrl.parallax.isActive(), false);
  assert.equal(banner.style.backgroundPosition, '');
}

{
  // Subpage banner with direct child .image skips parallax
  const env = createMockEnv();
  const banner = env.createNode('section', { id: 'banner', class: 'style1' });
  banner.appendChild(env.createNode('span', { class: 'image' }));
  env.body.appendChild(banner);

  const ctrl = mainApi.initMain(env);
  assert.equal(ctrl.parallax, null);
}

// 5. Tile data-position alignment & spotlight self-link focus cleanup
{
  const env = createMockEnv();

  const tiles = env.createNode('section', { class: 'tiles' });
  const article = env.createNode('article');
  const spanImg = env.createNode('span', { class: 'image' });
  const tileImg = env.createNode('img', { src: '/assets/images/ideas.webp', 'data-position': 'top center' });
  spanImg.appendChild(tileImg);
  article.appendChild(spanImg);
  tiles.appendChild(article);

  const spotlights = env.createNode('section', { class: 'spotlights' });
  const selfSection = env.createNode('section', { id: 'topic-a' });
  const selfLink = env.createNode('a', { class: 'image', href: '#topic-a' });
  selfSection.appendChild(selfLink);
  const crossSection = env.createNode('section', { id: 'philosophy' });
  const crossLink = env.createNode('a', { class: 'image', href: 'teaching/philosophy.html' });
  const otherAnchorLink = env.createNode('a', { class: 'image', href: '#topic-a' });
  crossSection.appendChild(crossLink);
  crossSection.appendChild(otherAnchorLink);
  spotlights.appendChild(selfSection);
  spotlights.appendChild(crossSection);

  env.body.appendChild(tiles);
  env.body.appendChild(spotlights);

  const ctrl = mainApi.initMain(env);
  assert.equal(ctrl.tileImagePositionsApplied, 1);
  assert.equal(tileImg.style.objectPosition, 'top center');

  assert.equal(ctrl.selfSpotlightsHidden, 1);
  assert.equal(selfLink.getAttribute('tabindex'), '-1');
  assert.equal(selfLink.getAttribute('aria-hidden'), 'true');
  assert.equal(crossLink.getAttribute('tabindex'), null);
  assert.equal(otherAnchorLink.getAttribute('tabindex'), null);
}

// 6. Graceful no-op on minimal pages lacking #menu, #header, and #banner
{
  const env = createMockEnv();
  const ctrl = mainApi.initMain(env);
  assert.equal(ctrl.menu, null);
  assert.equal(ctrl.headerReveal, null);
  assert.equal(ctrl.parallax, null);
  assert.equal(ctrl.tileImagePositionsApplied, 0);
  assert.equal(ctrl.selfSpotlightsHidden, 0);
}

console.log('Verified vanilla assets/js/main.js: WAI-ARIA menu modal/focus-trap/Escape, header reveal/fallback, scrolly + focus transfer, RAF/touch banner parallax, tile alignment, and spotlight cleanup');
