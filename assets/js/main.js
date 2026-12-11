/*
 * SECQUOIA site core UI interactions (dependency-free vanilla JavaScript).
 * Replaces legacy template scripts from Forty by HTML5 UP.
 */
(function (root) {
  'use strict';

  var FOCUSABLE_SELECTOR =
    'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])';
  var MENU_LOCK_MS = 350;
  var MENU_FOCUS_DELAY_MS = 50;
  var PARALLAX_INTENSITY = 0.275;

  function toArray(list) {
    return list ? Array.prototype.slice.call(list) : [];
  }

  function matchMediaQuery(win, query) {
    if (win && typeof win.matchMedia === 'function') {
      try {
        return win.matchMedia(query);
      } catch (_err) {
        return null;
      }
    }
    return null;
  }

  function addMediaChangeListener(mql, handler) {
    if (!mql || typeof handler !== 'function') return function () {};
    if (typeof mql.addEventListener === 'function') {
      mql.addEventListener('change', handler);
      return function () {
        if (typeof mql.removeEventListener === 'function') {
          mql.removeEventListener('change', handler);
        }
      };
    }
    if (typeof mql.addListener === 'function') {
      mql.addListener(handler);
      return function () {
        if (typeof mql.removeListener === 'function') {
          mql.removeListener(handler);
        }
      };
    }
    return function () {};
  }

  function getScrollY(win) {
    if (!win) return 0;
    if (typeof win.scrollY === 'number') return win.scrollY;
    if (typeof win.pageYOffset === 'number') return win.pageYOffset;
    if (win.document && win.document.documentElement && typeof win.document.documentElement.scrollTop === 'number') {
      return win.document.documentElement.scrollTop;
    }
    return 0;
  }

  function getElementHeight(el) {
    if (!el) return 0;
    if (typeof el.getBoundingClientRect === 'function') {
      var rect = el.getBoundingClientRect();
      if (rect && typeof rect.height === 'number' && rect.height > 0) {
        return rect.height;
      }
    }
    return typeof el.offsetHeight === 'number' ? el.offsetHeight : 0;
  }

  function hasDirectChildClass(parent, className) {
    if (!parent || !parent.children) return false;
    var kids = toArray(parent.children);
    for (var i = 0; i < kids.length; i += 1) {
      if (kids[i] && kids[i].classList && kids[i].classList.contains(className)) {
        return true;
      }
    }
    return false;
  }

  function findClosestAnchor(node, boundary) {
    var cur = node;
    while (cur && cur !== boundary) {
      if (cur.tagName && String(cur.tagName).toUpperCase() === 'A') {
        return cur;
      }
      cur = cur.parentElement || cur.parentNode || null;
    }
    return null;
  }

  function findClosestToggle(node, boundary) {
    var cur = node;
    while (cur && cur !== boundary) {
      if (cur.nodeType === 1) {
        var tag = String(cur.tagName || '').toUpperCase();
        var isToggleBtn = tag === 'BUTTON' && cur.classList && cur.classList.contains('menu-toggle');
        var isMenuLink = tag === 'A' && cur.getAttribute && cur.getAttribute('href') === '#menu';
        if (isToggleBtn || isMenuLink) {
          return cur;
        }
      }
      cur = cur.parentElement || cur.parentNode || null;
    }
    return null;
  }

  function isModifiedClick(event) {
    if (!event) return false;
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return true;
    if (typeof event.button === 'number' && event.button > 0) return true;
    if (typeof event.which === 'number' && event.which > 1) return true;
    return false;
  }

  function focusWithoutScroll(el) {
    if (!el || typeof el.focus !== 'function') return;
    try {
      el.focus({ preventScroll: true });
    } catch (_err) {
      el.focus();
    }
  }

  function focusScrollTarget(target) {
    if (!target || typeof target.focus !== 'function') return;
    var hadTabIndex = typeof target.hasAttribute === 'function'
      ? target.hasAttribute('tabindex')
      : (typeof target.getAttribute === 'function' && target.getAttribute('tabindex') !== null);
    if (!hadTabIndex && typeof target.setAttribute === 'function') {
      target.setAttribute('tabindex', '-1');
      if (typeof target.addEventListener === 'function') {
        var cleanup = function () {
          if (typeof target.removeAttribute === 'function') {
            target.removeAttribute('tabindex');
          }
          if (typeof target.removeEventListener === 'function') {
            target.removeEventListener('blur', cleanup);
          }
        };
        target.addEventListener('blur', cleanup);
      }
    }
    focusWithoutScroll(target);
  }

  function isSamePageOrExternalMenuLink(anchor, win) {
    if (!anchor || !anchor.getAttribute) return false;
    var targetAttr = String(anchor.getAttribute('target') || '').trim().toLowerCase();
    if (targetAttr === '_blank') return true;
    if (typeof anchor.hasAttribute === 'function' ? anchor.hasAttribute('download') : anchor.getAttribute('download') !== null) {
      return true;
    }
    var href = String(anchor.getAttribute('href') || '').trim();
    if (!href) return true;
    if (href.charAt(0) === '#') return true;
    if (win && win.location && typeof URL === 'function') {
      try {
        var base = win.location.href || ((win.location.origin || 'https://example.invalid') + (win.location.pathname || '/') + (win.location.search || ''));
        var current = new URL(base);
        var resolved = new URL(href, current);
        if (resolved.origin === current.origin
            && resolved.pathname === current.pathname
            && resolved.search === current.search
            && resolved.hash) {
          return true;
        }
      } catch (_err) {
        return false;
      }
    }
    return false;
  }

  function isElementVisible(el, boundary, win) {
    if (!el) return false;
    if (el.disabled) return false;
    var cur = el;
    while (cur && cur !== boundary) {
      if (cur.hidden) return false;
      if (cur.getAttribute && cur.getAttribute('aria-hidden') === 'true') return false;
      if (cur.style && (cur.style.display === 'none' || cur.style.visibility === 'hidden')) return false;
      cur = cur.parentElement || cur.parentNode || null;
    }
    if (win && typeof win.getComputedStyle === 'function') {
      var computed = win.getComputedStyle(el);
      if (computed && (computed.display === 'none' || computed.visibility === 'hidden')) {
        return false;
      }
    }
    if (typeof el.getClientRects === 'function') {
      return el.getClientRects().length > 0;
    }
    return true;
  }

  function getFocusableElements(container, win) {
    if (!container || typeof container.querySelectorAll !== 'function') return [];
    return toArray(container.querySelectorAll(FOCUSABLE_SELECTOR)).filter(function (el) {
      return isElementVisible(el, container, win);
    });
  }

  function applyTileImagePositions(doc) {
    if (!doc || typeof doc.querySelectorAll !== 'function') return 0;
    var imgs = toArray(doc.querySelectorAll('.tiles > article > .image > img[data-position]'));
    var applied = 0;
    imgs.forEach(function (img) {
      var pos = img.getAttribute ? String(img.getAttribute('data-position') || '').trim() : '';
      if (pos && img.style) {
        img.style.objectPosition = pos;
        applied += 1;
      }
    });
    return applied;
  }

  function hideSelfReferentialSpotlights(doc) {
    if (!doc || typeof doc.querySelectorAll !== 'function') return 0;
    var links = toArray(doc.querySelectorAll('.spotlights a.image[href^="#"]'));
    var updated = 0;
    links.forEach(function (link) {
      var href = link.getAttribute ? String(link.getAttribute('href') || '') : '';
      var targetId = href.slice(1);
      if (!targetId) return;
      var ancestor = link.parentElement || link.parentNode || null;
      while (ancestor) {
        if (ancestor.nodeType === 1 && String(ancestor.tagName || '').toUpperCase() === 'SECTION' && ancestor.id === targetId) {
          link.setAttribute('tabindex', '-1');
          link.setAttribute('aria-hidden', 'true');
          updated += 1;
          break;
        }
        ancestor = ancestor.parentElement || ancestor.parentNode || null;
      }
    });
    return updated;
  }

  function initSmoothScroll(doc, win, header) {
    if (!doc || !win || typeof doc.querySelectorAll !== 'function') return { count: 0 };
    var links = toArray(doc.querySelectorAll('.scrolly'));
    var bound = 0;

    links.forEach(function (link) {
      var href = link.getAttribute ? String(link.getAttribute('href') || '') : '';
      if (href.charAt(0) !== '#' || href.length < 2) return;
      bound += 1;

      link.addEventListener('click', function (event) {
        if (isModifiedClick(event)) return;
        var currentHref = link.getAttribute ? String(link.getAttribute('href') || '') : href;
        if (currentHref.charAt(0) !== '#' || currentHref.length < 2) return;

        var rawId = currentHref.slice(1);
        var targetId = rawId;
        try {
          targetId = decodeURIComponent(rawId);
        } catch (_err) {
          targetId = rawId;
        }

        var target = doc.getElementById ? doc.getElementById(targetId) : null;
        if (!target) return;

        if (event && typeof event.preventDefault === 'function') {
          event.preventDefault();
        }

        var scrollY = getScrollY(win);
        var rawTop = 0;
        if (typeof target.getBoundingClientRect === 'function') {
          rawTop = target.getBoundingClientRect().top + scrollY;
        } else if (typeof target.offsetTop === 'number') {
          rawTop = target.offsetTop;
        }
        var headerOffset = Math.max(getElementHeight(header) - 2, 0);
        var destination = Math.max(Math.round(Math.max(rawTop, 0) - headerOffset), 0);

        var reducedMotionMql = matchMediaQuery(win, '(prefers-reduced-motion: reduce)');
        var reducedMotion = Boolean(reducedMotionMql && reducedMotionMql.matches);
        var behavior = reducedMotion ? 'auto' : 'smooth';

        if (typeof win.scrollTo === 'function') {
          try {
            win.scrollTo({ top: destination, behavior: behavior });
          } catch (_err) {
            win.scrollTo(0, destination);
          }
        }

        focusScrollTarget(target);
      });
    });

    return { count: bound };
  }

  function initHeaderReveal(doc, win, header, banner) {
    if (!header || !banner || !header.classList || !header.classList.contains('alt')) {
      return null;
    }

    var inBanner = true;
    var observer = null;
    var observedMargin = null;

    function applyHeaderState(isInBanner) {
      if (isInBanner === inBanner) return;
      inBanner = isInBanner;
      if (isInBanner) {
        header.classList.add('alt');
      } else {
        header.classList.remove('alt');
        header.classList.add('reveal');
      }
    }

    function computeThreshold() {
      return Math.round(getElementHeight(header) + 10);
    }

    function updateFromRect() {
      if (typeof banner.getBoundingClientRect !== 'function') return;
      var rect = banner.getBoundingClientRect();
      var threshold = computeThreshold();
      applyHeaderState(rect.bottom > threshold);
    }

    function setupObserver() {
      if (typeof win.IntersectionObserver !== 'function') {
        return false;
      }
      var threshold = computeThreshold();
      var rootMargin = '-' + threshold + 'px 0px 0px 0px';
      if (observer && observedMargin === rootMargin) {
        return true;
      }
      if (observer && typeof observer.disconnect === 'function') {
        observer.disconnect();
      }
      observedMargin = rootMargin;
      observer = new win.IntersectionObserver(
        function (entries) {
          if (!entries || entries.length === 0) return;
          var entry = entries[entries.length - 1];
          applyHeaderState(Boolean(entry.isIntersecting));
        },
        {
          root: null,
          rootMargin: rootMargin,
          threshold: 0
        }
      );
      observer.observe(banner);
      return true;
    }

    var usingObserver = setupObserver();

    function onResizeOrLoad() {
      if (usingObserver) {
        setupObserver();
      } else {
        updateFromRect();
      }
    }

    if (typeof win.addEventListener === 'function') {
      if (!usingObserver) {
        win.addEventListener('scroll', updateFromRect, { passive: true });
      }
      win.addEventListener('resize', onResizeOrLoad, { passive: true });
      win.addEventListener('load', onResizeOrLoad);
    }

    if (!usingObserver) {
      updateFromRect();
    }

    return {
      mode: usingObserver ? 'IntersectionObserver' : 'scroll',
      update: usingObserver ? setupObserver : updateFromRect,
      disconnect: function () {
        if (observer && typeof observer.disconnect === 'function') {
          observer.disconnect();
        }
        if (typeof win.removeEventListener === 'function') {
          if (!usingObserver) {
            win.removeEventListener('scroll', updateFromRect);
          }
          win.removeEventListener('resize', onResizeOrLoad);
          win.removeEventListener('load', onResizeOrLoad);
        }
      }
    };
  }

  function initBannerParallax(win, banner) {
    if (!win || !banner || hasDirectChildClass(banner, 'image')) {
      return null;
    }

    var reducedMotionMql = matchMediaQuery(win, '(prefers-reduced-motion: reduce)');
    var mediumMql = matchMediaQuery(win, '(max-width: 980px)');
    var touchOnlyMql = matchMediaQuery(win, '(hover: none) and (pointer: coarse)');
    var active = false;
    var rafId = null;

    function shouldEnable() {
      if (reducedMotionMql && reducedMotionMql.matches) return false;
      if (mediumMql && mediumMql.matches) return false;
      if (touchOnlyMql && touchOnlyMql.matches) return false;
      return true;
    }

    function renderPosition() {
      rafId = null;
      if (!active || !banner.style) return;
      var bannerTop = typeof banner.offsetTop === 'number' ? banner.offsetTop : 0;
      var pos = Math.round(getScrollY(win)) - Math.round(bannerTop);
      var offset = Math.round(pos * -PARALLAX_INTENSITY);
      if (offset === 0) offset = 0;
      banner.style.backgroundPosition = 'center ' + offset + 'px';
    }

    function scheduleRender() {
      if (!active) return;
      if (typeof win.requestAnimationFrame === 'function') {
        if (rafId !== null) return;
        rafId = win.requestAnimationFrame(renderPosition);
      } else {
        renderPosition();
      }
    }

    function enable() {
      if (active) {
        renderPosition();
        return;
      }
      active = true;
      renderPosition();
      if (typeof win.addEventListener === 'function') {
        win.addEventListener('scroll', scheduleRender, { passive: true });
        win.addEventListener('resize', scheduleRender, { passive: true });
        win.addEventListener('load', scheduleRender);
      }
    }

    function disable() {
      if (!active) {
        if (banner.style) banner.style.backgroundPosition = '';
        return;
      }
      active = false;
      if (rafId !== null && typeof win.cancelAnimationFrame === 'function') {
        win.cancelAnimationFrame(rafId);
        rafId = null;
      }
      if (typeof win.removeEventListener === 'function') {
        win.removeEventListener('scroll', scheduleRender);
        win.removeEventListener('resize', scheduleRender);
        win.removeEventListener('load', scheduleRender);
      }
      if (banner.style) {
        banner.style.backgroundPosition = '';
      }
    }

    function sync() {
      if (shouldEnable()) {
        enable();
      } else {
        disable();
      }
    }

    var unbinders = [
      addMediaChangeListener(reducedMotionMql, sync),
      addMediaChangeListener(mediumMql, sync),
      addMediaChangeListener(touchOnlyMql, sync)
    ];

    sync();

    return {
      isActive: function () { return active; },
      sync: sync,
      destroy: function () {
        disable();
        unbinders.forEach(function (fn) { fn(); });
      }
    };
  }

  function initMenu(doc, win, opts) {
    if (!doc || !doc.body) return null;
    var menu = doc.getElementById ? doc.getElementById('menu') : null;
    if (!menu) return null;

    var body = doc.body;
    var wrapper = doc.getElementById ? doc.getElementById('wrapper') : null;
    var skipLinks = typeof doc.querySelectorAll === 'function' ? toArray(doc.querySelectorAll('.skip-link')) : [];
    var toggles = typeof doc.querySelectorAll === 'function'
      ? toArray(doc.querySelectorAll('#header .menu-toggle, #header a[href="#menu"]'))
      : [];

    var scheduleTimeout = (opts && opts.setTimeout) || (win && win.setTimeout ? win.setTimeout.bind(win) : setTimeout);
    var cancelTimeout = (opts && opts.clearTimeout) || (win && win.clearTimeout ? win.clearTimeout.bind(win) : clearTimeout);
    var lockMs = opts && typeof opts.lockMs === 'number' ? opts.lockMs : MENU_LOCK_MS;
    var focusDelayMs = opts && typeof opts.focusDelayMs === 'number' ? opts.focusDelayMs : MENU_FOCUS_DELAY_MS;

    // Allow #menu to hold interim programmatic focus while staying outside Tab order.
    if (typeof menu.setAttribute === 'function') {
      menu.setAttribute('tabindex', '-1');
    }

    // Wrap existing #menu children in <div class="inner"> if not already wrapped.
    var menuInner = null;
    if (menu.children) {
      var directChildren = toArray(menu.children);
      for (var i = 0; i < directChildren.length; i += 1) {
        if (directChildren[i] && directChildren[i].classList && directChildren[i].classList.contains('inner')) {
          menuInner = directChildren[i];
          break;
        }
      }
    }
    if (!menuInner) {
      menuInner = doc.createElement('div');
      menuInner.className = 'inner';
      var existingNodes = menu.childNodes ? toArray(menu.childNodes) : toArray(menu.children);
      existingNodes.forEach(function (child) {
        menuInner.appendChild(child);
      });
      menu.appendChild(menuInner);
    }

    // Add accessible close button if not already present.
    var closeBtn = menu.querySelector ? menu.querySelector('button.close') : null;
    if (!closeBtn) {
      closeBtn = doc.createElement('button');
      closeBtn.setAttribute('type', 'button');
      closeBtn.className = 'close';
      closeBtn.setAttribute('aria-label', 'Close menu');
      closeBtn.textContent = 'Close';
      menu.appendChild(closeBtn);
    }

    // Move #menu directly onto <body> so setting #wrapper.inert never traps #menu.
    if (menu.parentElement !== body && menu.parentNode !== body) {
      body.appendChild(menu);
    }

    var bgRegions = [];
    if (wrapper) bgRegions.push(wrapper);
    skipLinks.forEach(function (el) {
      if (bgRegions.indexOf(el) === -1) bgRegions.push(el);
    });

    var locked = false;
    var lockTimer = null;
    var focusTimer = null;
    var lastTrigger = null;

    function isVisible() {
      return Boolean(body.classList && body.classList.contains('is-menu-visible'));
    }

    function containsNode(container, target) {
      if (!container || !target) return false;
      return typeof container.contains === 'function' ? container.contains(target) : container === target;
    }

    function clearLock() {
      if (lockTimer !== null) {
        cancelTimeout(lockTimer);
        lockTimer = null;
      }
      locked = false;
    }

    function acquireLock() {
      if (locked) return false;
      locked = true;
      lockTimer = scheduleTimeout(function () {
        lockTimer = null;
        locked = false;
      }, lockMs);
      return true;
    }

    function clearFocusTimer() {
      if (focusTimer !== null) {
        cancelTimeout(focusTimer);
        focusTimer = null;
      }
    }

    function blurIfContained(container) {
      var activeEl = doc.activeElement || null;
      if (activeEl && containsNode(container, activeEl) && typeof activeEl.blur === 'function') {
        activeEl.blur();
      }
    }

    function setOpenState(isOpen, restoreFocus) {
      toggles.forEach(function (toggleEl) {
        toggleEl.setAttribute('aria-expanded', isOpen ? 'true' : 'false');
      });

      clearFocusTimer();

      if (isOpen) {
        // 1. Expose #menu first so it can safely receive focus.
        menu.inert = false;
        menu.removeAttribute('aria-hidden');

        // 2. Move focus out of background regions before hiding them (WAI-ARIA 1.2).
        var activeEl = doc.activeElement || null;
        var focusInBg = bgRegions.some(function (region) {
          return containsNode(region, activeEl);
        });
        if (focusInBg) {
          focusWithoutScroll(menu);
          bgRegions.forEach(blurIfContained);
        }

        // 3. Hide and inert background regions.
        bgRegions.forEach(function (region) {
          region.inert = true;
          region.setAttribute('aria-hidden', 'true');
        });

        // 4. Move focus to the first interactive link unless the user already tabbed inside #menu.
        focusTimer = scheduleTimeout(function () {
          focusTimer = null;
          if (!isVisible()) return;
          var currentActive = doc.activeElement || null;
          if (currentActive && currentActive !== menu && containsNode(menu, currentActive)) {
            return;
          }
          var focusable = getFocusableElements(menu, win);
          if (focusable.length > 0 && typeof focusable[0].focus === 'function') {
            focusable[0].focus();
          }
        }, focusDelayMs);
      } else {
        // 1. Restore background regions first so the menu trigger can receive focus.
        bgRegions.forEach(function (region) {
          region.inert = false;
          region.removeAttribute('aria-hidden');
        });

        // 2. Move or blur focus out of #menu before hiding it (WAI-ARIA 1.2).
        if (restoreFocus) {
          var targetToggle = lastTrigger || toggles[0] || null;
          if (targetToggle && typeof targetToggle.focus === 'function') {
            targetToggle.focus();
          }
        }
        blurIfContained(menu);

        // 3. Now safely inert and hide #menu.
        menu.inert = true;
        menu.setAttribute('aria-hidden', 'true');
      }
    }

    function show(triggerEl) {
      if (isVisible()) return false;
      if (!acquireLock()) return false;
      if (triggerEl) {
        lastTrigger = triggerEl;
      }
      body.classList.add('is-menu-visible');
      setOpenState(true, false);
      return true;
    }

    function hide(restoreFocus, options) {
      if (!isVisible()) return false;
      var force = Boolean(options && options.force);
      if (force) {
        clearLock();
      } else if (!acquireLock()) {
        return false;
      }
      body.classList.remove('is-menu-visible');
      setOpenState(false, Boolean(restoreFocus));
      return true;
    }

    function toggle(triggerEl) {
      if (isVisible()) {
        return hide(true);
      }
      return show(triggerEl);
    }

    // Initialize closed accessibility state cleanly without violating focus invariants.
    blurIfContained(menu);
    menu.inert = true;
    menu.setAttribute('aria-hidden', 'true');
    toggles.forEach(function (toggleEl) {
      toggleEl.setAttribute('aria-expanded', 'false');
    });

    menuInner.addEventListener('click', function (event) {
      if (event && typeof event.stopPropagation === 'function') {
        event.stopPropagation();
      }
      var anchor = findClosestAnchor(event ? event.target : null, menuInner);
      if (!anchor) return;
      if (isModifiedClick(event)) return;
      hide(isSamePageOrExternalMenuLink(anchor, win), { force: true });
    });

    closeBtn.addEventListener('click', function (event) {
      if (event && typeof event.stopPropagation === 'function') event.stopPropagation();
      if (event && typeof event.preventDefault === 'function') event.preventDefault();
      hide(true, { force: true });
    });

    menu.addEventListener('click', function (event) {
      if (event && typeof event.stopPropagation === 'function') event.stopPropagation();
      if (event && typeof event.preventDefault === 'function') event.preventDefault();
      hide(true);
    });

    body.addEventListener('click', function (event) {
      var trigger = findClosestToggle(event ? event.target : null, body);
      if (trigger) {
        if (event && typeof event.stopPropagation === 'function') event.stopPropagation();
        if (event && typeof event.preventDefault === 'function') event.preventDefault();
        toggle(trigger);
        return;
      }
      hide(containsNode(menu, doc.activeElement || null));
    });

    var keydownTarget = typeof doc.addEventListener === 'function' ? doc : body;
    keydownTarget.addEventListener('keydown', function (event) {
      if (!isVisible()) return;
      var key = event ? event.key : '';
      var keyCode = event ? event.keyCode : 0;

      if (key === 'Escape' || key === 'Esc' || keyCode === 27) {
        if (event && typeof event.preventDefault === 'function') event.preventDefault();
        hide(true, { force: true });
        return;
      }

      if (key === 'Tab' || keyCode === 9) {
        var focusable = getFocusableElements(menu, win);
        if (focusable.length === 0) return;
        var firstEl = focusable[0];
        var lastEl = focusable[focusable.length - 1];
        var activeEl = doc.activeElement || null;
        var insideMenu = containsNode(menu, activeEl);

        if (event.shiftKey && (activeEl === firstEl || activeEl === menu || !insideMenu)) {
          if (typeof event.preventDefault === 'function') event.preventDefault();
          if (typeof lastEl.focus === 'function') lastEl.focus();
        } else if (!event.shiftKey && (activeEl === lastEl || activeEl === menu || !insideMenu)) {
          if (typeof event.preventDefault === 'function') event.preventDefault();
          if (typeof firstEl.focus === 'function') firstEl.focus();
        }
      }
    });

    return {
      menu: menu,
      menuInner: menuInner,
      closeButton: closeBtn,
      show: show,
      hide: hide,
      toggle: toggle,
      isVisible: isVisible
    };
  }

  function initMain(env) {
    var win = (env && env.window) || (typeof window !== 'undefined' ? window : null);
    var doc = (env && env.document) || (win && win.document) || (typeof document !== 'undefined' ? document : null);
    if (!doc) return null;

    var header = doc.getElementById ? doc.getElementById('header') : null;
    var banner = doc.getElementById ? doc.getElementById('banner') : null;

    var tileCount = applyTileImagePositions(doc);
    var spotlightCount = hideSelfReferentialSpotlights(doc);
    var scrolly = initSmoothScroll(doc, win, header);
    var headerReveal = initHeaderReveal(doc, win, header, banner);
    var parallax = initBannerParallax(win, banner);
    var menu = initMenu(doc, win, env || {});

    return {
      tileImagePositionsApplied: tileCount,
      selfSpotlightsHidden: spotlightCount,
      scrolly: scrolly,
      headerReveal: headerReveal,
      parallax: parallax,
      menu: menu
    };
  }

  var api = {
    applyTileImagePositions: applyTileImagePositions,
    hideSelfReferentialSpotlights: hideSelfReferentialSpotlights,
    initSmoothScroll: initSmoothScroll,
    initHeaderReveal: initHeaderReveal,
    initBannerParallax: initBannerParallax,
    initMenu: initMenu,
    initMain: initMain
  };

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = api;
  } else {
    root.SECQUOIAMain = api;
    if (typeof document !== 'undefined') {
      if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', function () { initMain(); });
      } else {
        initMain();
      }
    }
  }
})(typeof window !== 'undefined' ? window : globalThis);
