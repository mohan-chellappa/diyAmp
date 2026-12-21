/* ============================================================================
 * js/system_spec_loader.js
 * Pure Vanilla JS Single-Source-of-Truth (SSOT) Loader for SYSTEM_SPEC.tsv
 * Rules enforced:
 *   - 2D Array data model (mirrors PHP 8.2 / MySQL API responses)
 *   - ZERO HTML strings in JS (pure DOM API only)
 *   - ZERO localStorage
 *   - Append-only soft-delete filtering (is_deleted === '0' active, '1' retired)
 * ============================================================================ */
(function (global) {
  'use strict';

  var COL = {
    SPEC_ID: 0,
    REV: 1,
    SECTION: 2,
    SPEC_KEY: 3,
    TITLE: 4,
    VALUE: 5,
    IMAGE_PATH: 6,
    DOC_PATH: 7,
    UPDATED_AT: 8,
    IS_DELETED: 9,
    REPLACED_BY: 10,
    CHANGE_REASON: 11
  };

  function el(tag, attrs, parent) {
    var node = document.createElement(tag);
    if (attrs) {
      Object.keys(attrs).forEach(function (k) {
        if (k === 'text') {
          node.textContent = attrs[k];
        } else if (k === 'className') {
          node.className = attrs[k];
        } else {
          node.setAttribute(k, attrs[k]);
        }
      });
    }
    if (parent) {
      parent.appendChild(node);
    }
    return node;
  }

  function parseTSVTo2D(text) {
    var lines = text.replace(/\r\n/g, '\n').replace(/\r/g, '\n').split('\n');
    var table = [];
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].trim() === '') {
        continue;
      }
      var cols = lines[i].split('\t');
      while (cols.length < 12) {
        cols.push('');
      }
      table.push(cols);
    }
    return table;
  }

  function buildIndex(table2D) {
    var headers = table2D.length > 0 ? table2D[0] : [];
    var allRows = table2D.slice(1);
    var activeRows = [];
    var retiredRows = [];
    var byKey = {};
    var byId = {};
    var bySection = {};
    var latestRev = '';
    var latestDate = '';

    var integrityErrors = [];
    var seenIds = {};
    var seenActiveKeys = {};

    allRows.forEach(function (row) {
      var id = row[COL.SPEC_ID];
      var rev = row[COL.REV];
      var section = row[COL.SECTION];
      var key = row[COL.SPEC_KEY];
      var updated = row[COL.UPDATED_AT];
      var delFlag = row[COL.IS_DELETED];
      var isDel = delFlag === '1';

      if (!id) {
        integrityErrors.push('Missing PRIMARY KEY spec_id');
      } else if (seenIds[id]) {
        integrityErrors.push('Duplicate PRIMARY KEY: ' + id);
      } else {
        seenIds[id] = true;
      }

      if (delFlag !== '0' && delFlag !== '1') {
        integrityErrors.push(id + ': invalid is_deleted flag (' + delFlag + ')');
      }

      byId[id] = row;

      if (isDel) {
        retiredRows.push(row);
      } else {
        if (seenActiveKeys[key]) {
          integrityErrors.push('Duplicate ACTIVE spec_key: ' + key + ' (' + seenActiveKeys[key] + ', ' + id + ')');
        } else {
          seenActiveKeys[key] = id;
        }
        activeRows.push(row);
        byKey[key] = row;
        if (!bySection[section]) {
          bySection[section] = [];
        }
        bySection[section].push(row);
        if (rev > latestRev) {
          latestRev = rev;
        }
        if (updated > latestDate) {
          latestDate = updated;
        }
      }
    });

    retiredRows.forEach(function (row) {
      var rep = row[COL.REPLACED_BY];
      if (rep && !byId[rep]) {
        integrityErrors.push(row[COL.SPEC_ID] + ': broken FK replaced_by -> ' + rep);
      }
    });

    return {
      COL: COL,
      headers: headers,
      allRows: allRows,
      activeRows: activeRows,
      retiredRows: retiredRows,
      byKey: byKey,
      byId: byId,
      bySection: bySection,
      latestRev: latestRev || '3.1',
      latestDate: latestDate || '',
      integrityErrors: integrityErrors
    };
  }

  function load(tsvPath) {
    var url = (tsvPath || 'SYSTEM_SPEC.tsv') + '?t=' + Date.now();
    return fetch(url)
      .then(function (res) {
        if (!res.ok) {
          throw new Error('Failed to load ' + url + ' (HTTP ' + res.status + ')');
        }
        return res.text();
      })
      .then(function (text) {
        return buildIndex(parseTSVTo2D(text));
      });
  }

  function bindDataAttrs(spec, root) {
    var scope = root || document;

    var titleNodes = scope.querySelectorAll('[data-spec-title]');
    Array.prototype.forEach.call(titleNodes, function (node) {
      var row = spec.byKey[node.getAttribute('data-spec-title')];
      if (row) {
        node.textContent = row[COL.TITLE];
      }
    });

    var valueNodes = scope.querySelectorAll('[data-spec-value]');
    Array.prototype.forEach.call(valueNodes, function (node) {
      var row = spec.byKey[node.getAttribute('data-spec-value')];
      if (row) {
        node.textContent = row[COL.VALUE];
      }
    });

    var imgNodes = scope.querySelectorAll('[data-spec-img]');
    Array.prototype.forEach.call(imgNodes, function (node) {
      var row = spec.byKey[node.getAttribute('data-spec-img')];
      if (row && row[COL.IMAGE_PATH]) {
        node.setAttribute('src', row[COL.IMAGE_PATH]);
        node.setAttribute('alt', row[COL.TITLE]);
      }
    });

    var docNodes = scope.querySelectorAll('[data-spec-doc]');
    Array.prototype.forEach.call(docNodes, function (node) {
      var row = spec.byKey[node.getAttribute('data-spec-doc')];
      if (row && row[COL.DOC_PATH]) {
        node.setAttribute('href', row[COL.DOC_PATH]);
      }
    });
  }

  function mountBanner(container, spec) {
    if (!container) {
      return;
    }
    while (container.firstChild) {
      container.removeChild(container.firstChild);
    }

    var bar = el('div', {
      className: 'w3-bar w3-round w3-small',
      style: 'background:#0f172a; border:1px solid #1e3a5f; padding:6px 12px; display:flex; flex-wrap:wrap; align-items:center; justify-content:space-between; gap:8px; margin-bottom:10px;'
    }, container);

    var left = el('span', { style: 'color:#94a3b8;' }, bar);
    el('span', {
      className: 'w3-tag w3-round w3-green',
      style: 'font-size:10px; margin-right:8px;',
      text: 'SSOT LIVE'
    }, left);
    el('span', {
      style: 'color:#e2e8f0; font-weight:bold;',
      text: 'SYSTEM_SPEC.tsv'
    }, left);
    el('span', {
      text: '  •  Rev ' + spec.latestRev + '  •  ' + spec.activeRows.length + ' Active Specs  •  ' + spec.retiredRows.length + ' Soft-Deleted History  •  Updated ' + spec.latestDate
    }, left);

    var right = el('span', { style: 'display:flex; gap:8px; align-items:center;' }, bar);
    el('a', {
      href: 'DIY_AMP_SINGLE_SOURCE_OF_TRUTH.pdf',
      className: 'w3-button w3-tiny w3-round w3-amber',
      style: 'padding:4px 10px; text-decoration:none; font-weight:bold;',
      text: 'Master PDF'
    }, right);
    el('a', {
      href: 'SYSTEM_SPEC_EXPLORER.html',
      className: 'w3-button w3-tiny w3-round w3-blue',
      style: 'padding:4px 10px; text-decoration:none;',
      text: 'Open SSOT Explorer'
    }, right);
    el('a', {
      href: 'BOM_DATABASE_DASHBOARD.html',
      className: 'w3-button w3-tiny w3-round w3-dark-grey',
      style: 'padding:4px 10px; text-decoration:none;',
      text: 'Open BOM'
    }, right);
  }

  function autoInit() {
    var bannerHost = document.getElementById('ssot-banner');
    var hasBound = document.querySelector('[data-spec-title],[data-spec-value],[data-spec-img],[data-spec-doc]');
    if (!bannerHost && !hasBound) {
      return;
    }
    load().then(function (spec) {
      bindDataAttrs(spec, document);
      if (bannerHost) {
        mountBanner(bannerHost, spec);
      }
      global.SYSTEM_SPEC_DATA = spec;
    }).catch(function (err) {
      if (bannerHost) {
        bannerHost.textContent = 'SSOT note: Serve via GitHub Pages or local HTTP server to auto-hydrate SYSTEM_SPEC.tsv (' + err.message + ')';
      }
    });
  }

  global.SystemSpec = {
    COL: COL,
    load: load,
    parseTSVTo2D: parseTSVTo2D,
    buildIndex: buildIndex,
    bindDataAttrs: bindDataAttrs,
    mountBanner: mountBanner,
    el: el
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', autoInit);
  } else {
    autoInit();
  }
})(window);
