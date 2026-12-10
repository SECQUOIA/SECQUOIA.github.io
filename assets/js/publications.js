(function (root) {
  'use strict';

  var SEARCH_DEBOUNCE_MS = 250;

  function normalizeText(value) {
    var str = String(value || '');
    if (typeof str.normalize === 'function') {
      str = str.normalize('NFD').replace(/[\u0300-\u036f]/g, '');
    }
    return str.replace(/\s+/g, ' ').trim().toLowerCase();
  }

  function resolveFilterType(rawType, validTypes) {
    var cleaned = String(rawType || '').trim().toLowerCase();
    if (!cleaned || cleaned === 'all') {
      return 'all';
    }
    for (var i = 0; i < validTypes.length; i += 1) {
      if (validTypes[i].toLowerCase() === cleaned) {
        return validTypes[i];
      }
    }
    return 'all';
  }

  function parseQueryState(search, validTypes) {
    var params = new URLSearchParams(search || '');
    var rawType = params.get('type');
    var rawQuery = params.get('q');
    return {
      type: resolveFilterType(rawType, validTypes),
      query: rawQuery ? rawQuery.trim() : ''
    };
  }

  function buildUpdatedUrl(locationLike, activeType, query) {
    var pathname = (locationLike && locationLike.pathname) || '';
    var hash = (locationLike && locationLike.hash) || '';
    var params = new URLSearchParams((locationLike && locationLike.search) || '');

    if (activeType && activeType !== 'all') {
      params.set('type', activeType);
    } else {
      params.delete('type');
    }

    var trimmedQuery = String(query || '').trim();
    if (trimmedQuery) {
      params.set('q', trimmedQuery);
    } else {
      params.delete('q');
    }

    var qs = params.toString();
    return pathname + (qs ? '?' + qs : '') + hash;
  }

  function buildExportFilename(activeType, query) {
    var parts = ['secquoia-publications'];
    if (activeType && activeType !== 'all') {
      var typeSlug = normalizeText(activeType).replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
      if (typeSlug) parts.push(typeSlug);
    }
    var querySlug = normalizeText(query).replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 32).replace(/-+$/, '');
    if (querySlug) parts.push(querySlug);
    return parts.join('-') + '.bib';
  }

  function extractBibtexSearchValues(rawBibtex) {
    var values = [];
    var lines = String(rawBibtex || '').split(/\r?\n/);
    for (var i = 0; i < lines.length; i += 1) {
      var line = lines[i].trim();
      if (!line || line.charAt(0) === '@' || line === '}') continue;
      var eqIdx = line.indexOf('=');
      if (eqIdx === -1) continue;
      var val = line.slice(eqIdx + 1).trim();
      if (val.slice(-1) === ',') val = val.slice(0, -1).trim();
      if ((val.charAt(0) === '{' && val.slice(-1) === '}') ||
          (val.charAt(0) === '"' && val.slice(-1) === '"')) {
        val = val.slice(1, -1);
      }
      val = val.replace(/\\([&%#_])/g, '$1').replace(/[{}]/g, '');
      if (val) values.push(val);
    }
    return values.join(' ');
  }

  function extractItemSearchText(item) {
    var parts = [];
    var authors = item.getAttribute('data-authors') || '';
    var type = item.getAttribute('data-type') || '';
    var year = item.getAttribute('data-year') || '';
    if (authors) parts.push(authors);
    if (type) parts.push(type);
    if (year) parts.push(year);

    if (item.childNodes && item.childNodes.length) {
      var citeChunks = [];
      for (var i = 0; i < item.childNodes.length; i += 1) {
        var child = item.childNodes[i];
        var isActions = child && child.nodeType === 1 &&
          child.classList && child.classList.contains('pub-meta-actions');
        if (!isActions) {
          citeChunks.push(child.textContent || '');
        }
      }
      parts.push(citeChunks.join(''));
    } else {
      parts.push(item.textContent || '');
    }

    var bibCode = item.querySelector ? item.querySelector('details.pub-bibtex pre code') : null;
    if (bibCode && bibCode.textContent) {
      var bibValues = extractBibtexSearchValues(bibCode.textContent);
      if (bibValues) parts.push(bibValues);
    }

    return normalizeText(parts.join(' '));
  }

  function collectVisibleBibtex(items) {
    var entries = [];
    for (var i = 0; i < items.length; i += 1) {
      var item = items[i];
      if (item.hidden) continue;
      if ((item.getAttribute('data-type') || '') === 'Presentation') continue;
      var codeEl = item.querySelector ? item.querySelector('details.pub-bibtex pre code') : null;
      if (!codeEl) continue;
      var block = String(codeEl.textContent || '').trim();
      if (block) entries.push(block);
    }
    return entries;
  }

  function formatBibtexExport(entries) {
    if (!entries || !entries.length) return '';
    return entries.join('\n\n') + '\n';
  }

  function initPublications(env) {
    var win = (env && env.window) || (typeof window !== 'undefined' ? window : null);
    var doc = (env && env.document) || (win && win.document) || (typeof document !== 'undefined' ? document : null);
    if (!doc) return null;

    var controls = doc.getElementById('pub-controls');
    if (!controls) return null;

    var buttons = Array.prototype.slice.call(controls.querySelectorAll('.pub-filter-btn'));
    var searchInput = doc.getElementById('pub-search');
    var statusEl = doc.getElementById('pub-filter-status');
    var exportBtn = doc.getElementById('pub-export-bib');
    var resetBtn = doc.getElementById('pub-reset-filters');
    var yearNav = doc.getElementById('pub-year-nav');
    var yearNavItems = yearNav ? Array.prototype.slice.call(yearNav.querySelectorAll('[data-year-nav-item]')) : [];
    var items = Array.prototype.slice.call(doc.querySelectorAll('.pub-item'));
    var groups = Array.prototype.slice.call(doc.querySelectorAll('.pub-year-group'));

    var validTypes = buttons.map(function (btn) {
      return btn.getAttribute('data-filter') || 'all';
    });

    var buttonMeta = buttons.map(function (btn) {
      var labelEl = btn.querySelector('.pub-filter-label');
      var countEl = btn.querySelector('.pub-filter-count');
      var baseLabel = labelEl ? (labelEl.textContent || '').trim() : (btn.textContent || '').trim();
      return {
        btn: btn,
        type: btn.getAttribute('data-filter') || 'all',
        baseLabel: baseLabel,
        labelEl: labelEl,
        countEl: countEl
      };
    });

    var itemCache = items.map(function (item) {
      return {
        el: item,
        type: item.getAttribute('data-type') || '',
        searchText: extractItemSearchText(item)
      };
    });

    var initial = parseQueryState(win && win.location ? win.location.search : '', validTypes);
    var activeType = initial.type;
    if (searchInput) {
      searchInput.value = initial.query;
    }

    var debounceTimer = null;
    function setTimer(fn, delay) {
      if (win && typeof win.setTimeout === 'function') {
        return win.setTimeout(fn, delay);
      }
      return setTimeout(fn, delay);
    }
    function clearTimer(id) {
      if (id === null || id === undefined) return;
      if (win && typeof win.clearTimeout === 'function') {
        win.clearTimeout(id);
        return;
      }
      clearTimeout(id);
    }
    function cancelDebounce() {
      if (debounceTimer !== null) {
        clearTimer(debounceTimer);
        debounceTimer = null;
      }
    }

    function syncPressedButtons() {
      buttons.forEach(function (btn) {
        var btnType = btn.getAttribute('data-filter') || 'all';
        btn.setAttribute('aria-pressed', btnType === activeType ? 'true' : 'false');
      });
    }

    function updateStatus(shown, rawQuery) {
      if (!statusEl) return;
      var parts = [];
      if (activeType !== 'all') parts.push('category: ' + activeType);
      if (rawQuery) parts.push('search: "' + rawQuery + '"');
      var suffix = parts.length ? ' (' + parts.join(', ') + ')' : '';
      statusEl.textContent = 'Showing ' + shown + ' of ' + items.length + ' entries' + suffix + '.';
    }

    function syncUrl() {
      if (!win || !win.history || typeof win.history.replaceState !== 'function' || !win.location) {
        return;
      }
      var rawQuery = searchInput ? (searchInput.value || '').trim() : '';
      var nextUrl = buildUpdatedUrl(win.location, activeType, rawQuery);
      var currentUrl = (win.location.pathname || '') + (win.location.search || '') + (win.location.hash || '');
      if (nextUrl !== currentUrl) {
        try {
          win.history.replaceState(null, '', nextUrl);
        } catch (_err) {
          // Ignore SecurityError in opaque origins (e.g., file://)
        }
      }
    }

    function applyFilters(options) {
      var shouldSyncUrl = !(options && options.syncUrl === false);
      var deferSync = Boolean(options && options.debounce);
      var rawQuery = searchInput ? (searchInput.value || '').trim() : '';
      var normQuery = normalizeText(rawQuery);
      var shown = 0;
      var categoryCounts = { all: 0 };

      itemCache.forEach(function (entry) {
        var matchesQuery = !normQuery || entry.searchText.indexOf(normQuery) !== -1;
        if (matchesQuery) {
          categoryCounts.all += 1;
          categoryCounts[entry.type] = (categoryCounts[entry.type] || 0) + 1;
        }
        var matchesType = (activeType === 'all') || (entry.type === activeType);
        var visible = matchesType && matchesQuery;
        entry.el.hidden = !visible;
        if (visible) shown += 1;
      });

      buttonMeta.forEach(function (meta) {
        var count = categoryCounts[meta.type] || 0;
        if (meta.countEl) {
          meta.countEl.textContent = '(' + count + ')';
        } else {
          meta.btn.textContent = meta.baseLabel + ' (' + count + ')';
        }
      });

      var visibleYears = {};
      var anyGroupVisible = false;
      groups.forEach(function (group) {
        var anyVisible = group.querySelector('.pub-item:not([hidden])') !== null;
        group.hidden = !anyVisible;
        if (anyVisible) {
          anyGroupVisible = true;
          var yr = group.getAttribute('data-year-group') || '';
          if (yr) visibleYears[yr] = true;
        }
      });

      if (yearNav) {
        yearNavItems.forEach(function (li) {
          var yr = li.getAttribute('data-year-nav-item') || '';
          li.hidden = !visibleYears[yr];
        });
        yearNav.hidden = !anyGroupVisible;
      }

      var exportable = collectVisibleBibtex(items);
      if (exportBtn) {
        exportBtn.disabled = exportable.length === 0;
        exportBtn.textContent = 'Download filtered .bib (' + exportable.length + ')';
      }

      if (resetBtn) {
        resetBtn.hidden = (activeType === 'all' && !rawQuery);
      }

      syncPressedButtons();

      cancelDebounce();
      if (deferSync) {
        debounceTimer = setTimer(function () {
          debounceTimer = null;
          updateStatus(shown, rawQuery);
          if (shouldSyncUrl) {
            syncUrl();
          }
        }, SEARCH_DEBOUNCE_MS);
      } else {
        updateStatus(shown, rawQuery);
        if (shouldSyncUrl) {
          syncUrl();
        }
      }

      return {
        shown: shown,
        total: items.length,
        activeType: activeType,
        query: rawQuery,
        categoryCounts: categoryCounts,
        exportableCount: exportable.length
      };
    }

    buttons.forEach(function (btn) {
      btn.addEventListener('click', function () {
        activeType = btn.getAttribute('data-filter') || 'all';
        applyFilters({ syncUrl: true, debounce: false });
      });
    });

    if (searchInput) {
      searchInput.addEventListener('input', function () {
        applyFilters({ syncUrl: true, debounce: true });
      });
      searchInput.addEventListener('change', function () {
        applyFilters({ syncUrl: true, debounce: false });
      });
    }

    if (resetBtn) {
      resetBtn.addEventListener('click', function () {
        activeType = 'all';
        if (searchInput) {
          searchInput.value = '';
        }
        applyFilters({ syncUrl: true, debounce: false });
        if (searchInput && typeof searchInput.focus === 'function') {
          searchInput.focus();
        }
      });
    }

    if (exportBtn) {
      exportBtn.addEventListener('click', function () {
        var entries = collectVisibleBibtex(items);
        if (!entries.length) return;
        var payload = formatBibtexExport(entries);
        var rawQuery = searchInput ? (searchInput.value || '').trim() : '';
        var filename = buildExportFilename(activeType, rawQuery);
        var BlobCtor = (win && win.Blob) || (typeof Blob !== 'undefined' ? Blob : null);
        var UrlApi = (win && win.URL) || (typeof URL !== 'undefined' ? URL : null);
        if (!BlobCtor || !UrlApi || typeof UrlApi.createObjectURL !== 'function') return;

        var blob = new BlobCtor([payload], { type: 'application/x-bibtex;charset=utf-8' });
        var objectUrl = UrlApi.createObjectURL(blob);
        var anchor = doc.createElement('a');
        anchor.href = objectUrl;
        anchor.download = filename;
        anchor.style.display = 'none';
        if (doc.body && typeof doc.body.appendChild === 'function') {
          doc.body.appendChild(anchor);
          anchor.click();
          doc.body.removeChild(anchor);
        } else {
          anchor.click();
        }
        if (typeof UrlApi.revokeObjectURL === 'function') {
          setTimer(function () { UrlApi.revokeObjectURL(objectUrl); }, 1000);
        }
      });
    }

    if (win && typeof win.addEventListener === 'function') {
      win.addEventListener('popstate', function () {
        cancelDebounce();
        var popped = parseQueryState(win.location ? win.location.search : '', validTypes);
        activeType = popped.type;
        if (searchInput) {
          searchInput.value = popped.query;
        }
        applyFilters({ syncUrl: false, debounce: false });
      });
    }

    var clipboard = (win && win.navigator && win.navigator.clipboard) ||
      (typeof navigator !== 'undefined' ? navigator.clipboard : null);
    if (clipboard && typeof clipboard.writeText === 'function') {
      Array.prototype.slice.call(doc.querySelectorAll('details.pub-bibtex')).forEach(function (det) {
        if (det.querySelector('.pub-copy-btn')) return;
        var summary = det.querySelector('summary');
        var codeEl = det.querySelector('code');
        if (!summary || !codeEl) return;
        var copyBtn = doc.createElement('button');
        copyBtn.type = 'button';
        copyBtn.className = 'button small pub-copy-btn';
        copyBtn.textContent = 'Copy BibTeX';
        copyBtn.addEventListener('click', function () {
          clipboard.writeText(codeEl.textContent || '').then(function () {
            copyBtn.textContent = 'Copied!';
            setTimer(function () { copyBtn.textContent = 'Copy BibTeX'; }, 1800);
          }).catch(function () {
            copyBtn.textContent = 'Copy failed';
            setTimer(function () { copyBtn.textContent = 'Copy BibTeX'; }, 1800);
          });
        });
        det.appendChild(copyBtn);
      });
    }

    // Apply initial query-parameter state without mutating incoming URLs,
    // then reveal controls only after initialization completes cleanly.
    var state = applyFilters({ syncUrl: false, debounce: false });
    controls.hidden = false;

    return {
      applyFilters: applyFilters,
      getState: function () {
        return {
          activeType: activeType,
          query: searchInput ? (searchInput.value || '').trim() : '',
          exportable: collectVisibleBibtex(items)
        };
      },
      initialState: state
    };
  }

  var api = {
    SEARCH_DEBOUNCE_MS: SEARCH_DEBOUNCE_MS,
    normalizeText: normalizeText,
    resolveFilterType: resolveFilterType,
    parseQueryState: parseQueryState,
    buildUpdatedUrl: buildUpdatedUrl,
    buildExportFilename: buildExportFilename,
    extractBibtexSearchValues: extractBibtexSearchValues,
    extractItemSearchText: extractItemSearchText,
    collectVisibleBibtex: collectVisibleBibtex,
    formatBibtexExport: formatBibtexExport,
    initPublications: initPublications
  };

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = api;
  } else {
    root.SECQUOIAPublications = api;
    if (typeof document !== 'undefined') {
      if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', function () { initPublications(); });
      } else {
        initPublications();
      }
    }
  }
})(typeof window !== 'undefined' ? window : globalThis);
