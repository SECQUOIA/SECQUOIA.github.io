(function (root) {
  'use strict';

  function resolveCategory(rawCategory, validCategories) {
    var cleaned = String(rawCategory || '').trim().toLowerCase();
    if (!cleaned || cleaned === 'all') {
      return 'all';
    }
    for (var i = 0; i < validCategories.length; i += 1) {
      if (validCategories[i].toLowerCase() === cleaned) {
        return validCategories[i];
      }
    }
    return 'all';
  }

  function parseQueryState(search, validCategories) {
    var params = new URLSearchParams(search || '');
    var rawCategory = params.get('category');
    return {
      category: resolveCategory(rawCategory, validCategories)
    };
  }

  function buildUpdatedUrl(locationLike, activeCategory) {
    var pathname = (locationLike && locationLike.pathname) || '';
    var hash = (locationLike && locationLike.hash) || '';
    var params = new URLSearchParams((locationLike && locationLike.search) || '');

    if (activeCategory && activeCategory !== 'all') {
      params.set('category', activeCategory);
    } else {
      params.delete('category');
    }

    var qs = params.toString();
    return pathname + (qs ? '?' + qs : '') + hash;
  }

  function initNews(env) {
    var win = (env && env.window) || (typeof window !== 'undefined' ? window : null);
    var doc = (env && env.document) || (win && win.document) || (typeof document !== 'undefined' ? document : null);
    if (!doc) return null;

    var controls = doc.getElementById('news-controls');
    if (!controls) return null;

    var buttons = Array.prototype.slice.call(controls.querySelectorAll('.news-filter-btn'));
    var statusEl = doc.getElementById('news-filter-status');
    var resetBtn = doc.getElementById('news-reset-filters');
    var emptyStateEl = doc.getElementById('news-empty-state');
    var tilesSection = doc.getElementById('two');
    var tiles = Array.prototype.slice.call(doc.querySelectorAll('.news-tile'));

    var validCategories = buttons.map(function (btn) {
      return btn.getAttribute('data-filter') || 'all';
    });

    var labelsByCategory = {};
    var buttonMeta = buttons.map(function (btn) {
      var category = btn.getAttribute('data-filter') || 'all';
      var labelEl = btn.querySelector('.news-filter-label');
      var countEl = btn.querySelector('.news-filter-count');
      var baseLabel = labelEl ? (labelEl.textContent || '').trim() : (btn.textContent || '').trim();
      labelsByCategory[category] = baseLabel;
      return {
        btn: btn,
        category: category,
        baseLabel: baseLabel,
        labelEl: labelEl,
        countEl: countEl
      };
    });

    var categoryCounts = { all: tiles.length };
    var tileEntries = tiles.map(function (tile) {
      var kind = String(tile.getAttribute('data-kind') || 'news').trim().toLowerCase() || 'news';
      categoryCounts[kind] = (categoryCounts[kind] || 0) + 1;
      return {
        el: tile,
        kind: kind
      };
    });

    var initial = parseQueryState(win && win.location ? win.location.search : '', validCategories);
    var activeCategory = initial.category;

    function syncPressedButtons() {
      buttons.forEach(function (btn) {
        var btnCat = btn.getAttribute('data-filter') || 'all';
        btn.setAttribute('aria-pressed', btnCat === activeCategory ? 'true' : 'false');
      });
    }

    function syncButtonCounts() {
      buttonMeta.forEach(function (meta) {
        var count = categoryCounts[meta.category] || 0;
        if (meta.countEl) {
          meta.countEl.textContent = '(' + count + ')';
        } else {
          meta.btn.textContent = meta.baseLabel + ' (' + count + ')';
        }
      });
    }

    function updateStatus(shown) {
      if (!statusEl) return;
      var suffix = '';
      if (activeCategory !== 'all') {
        var catLabel = labelsByCategory[activeCategory] || activeCategory;
        suffix = ' (category: ' + catLabel + ')';
      }
      var noun = tiles.length === 1 ? 'post' : 'posts';
      statusEl.textContent = 'Showing ' + shown + ' of ' + tiles.length + ' ' + noun + suffix + '.';
    }

    function syncUrl() {
      if (!win || !win.history || typeof win.history.replaceState !== 'function' || !win.location) {
        return;
      }
      var nextUrl = buildUpdatedUrl(win.location, activeCategory);
      var currentUrl = (win.location.pathname || '') + (win.location.search || '') + (win.location.hash || '');
      if (nextUrl !== currentUrl) {
        try {
          win.history.replaceState(null, '', nextUrl);
        } catch (_err) {
          // Ignore SecurityError in opaque origins (e.g., file://)
        }
      }
    }

    function applyFilter(options) {
      var shouldSyncUrl = !(options && options.syncUrl === false);
      var shown = 0;

      tileEntries.forEach(function (entry) {
        var visible = (activeCategory === 'all') || (entry.kind === activeCategory);
        entry.el.hidden = !visible;
        if (visible) shown += 1;
      });

      if (tilesSection && tilesSection.classList) {
        if (activeCategory === 'all') {
          tilesSection.classList.remove('is-filtered');
        } else {
          tilesSection.classList.add('is-filtered');
        }
        tilesSection.hidden = shown === 0;
      }

      if (emptyStateEl) {
        emptyStateEl.hidden = shown > 0;
      }

      if (resetBtn) {
        resetBtn.hidden = activeCategory === 'all';
      }

      syncButtonCounts();
      syncPressedButtons();
      updateStatus(shown);

      if (shouldSyncUrl) {
        syncUrl();
      }

      return {
        shown: shown,
        total: tiles.length,
        activeCategory: activeCategory,
        categoryCounts: Object.assign({}, categoryCounts)
      };
    }

    buttons.forEach(function (btn) {
      btn.addEventListener('click', function () {
        activeCategory = btn.getAttribute('data-filter') || 'all';
        applyFilter({ syncUrl: true });
      });
    });

    if (resetBtn) {
      resetBtn.addEventListener('click', function () {
        activeCategory = 'all';
        applyFilter({ syncUrl: true });
        if (buttons[0] && typeof buttons[0].focus === 'function') {
          buttons[0].focus();
        }
      });
    }

    if (win && typeof win.addEventListener === 'function') {
      win.addEventListener('popstate', function () {
        var popped = parseQueryState(win.location ? win.location.search : '', validCategories);
        activeCategory = popped.category;
        applyFilter({ syncUrl: false });
      });
    }

    // Apply initial query-parameter state without mutating incoming URLs,
    // then reveal controls only after initialization completes cleanly.
    var state = applyFilter({ syncUrl: false });
    controls.hidden = false;

    return {
      applyFilter: applyFilter,
      getState: function () {
        return {
          activeCategory: activeCategory,
          categoryCounts: Object.assign({}, categoryCounts)
        };
      },
      initialState: state
    };
  }

  var api = {
    resolveCategory: resolveCategory,
    parseQueryState: parseQueryState,
    buildUpdatedUrl: buildUpdatedUrl,
    initNews: initNews
  };

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = api;
  } else {
    root.SECQUOIANews = api;
    if (typeof document !== 'undefined') {
      if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', function () { initNews(); });
      } else {
        initNews();
      }
    }
  }
})(typeof window !== 'undefined' ? window : globalThis);
