(function () {
  "use strict";
  function setupOutline() {
    const rail = document.querySelector(".unit-navigation");
    const articles = Array.from(document.querySelectorAll("article.symbol[id]"));
    if (!rail || !articles.length) return;
    const wide = window.matchMedia("(min-width: 1000px)");
    const unit = document.querySelector(".unit-heading h1").textContent + ".";
    const entries = articles.map(article => {
      const full = article.querySelector("h3").textContent;
      const name = full.startsWith(unit) ? full.slice(unit.length) : full;
      const signature = article.querySelector(".declaration");
      const code = signature ? signature.textContent.trim() : "";
      return {article, name, code, key: (name + " " + code).toLowerCase()};
    });
    const names = new Set(), repeated = new Set();
    for (const entry of entries) {
      if (names.has(entry.name)) repeated.add(entry.name);
      names.add(entry.name);
    }
    const outline = document.createElement("details");
    outline.className = "unit-outline";
    const summary = document.createElement("summary");
    summary.textContent = "Symbols in this unit (" + entries.length + ")";
    const filter = document.createElement("input");
    filter.type = "search";
    filter.placeholder = "Filter by name or type";
    filter.setAttribute("aria-label", "Filter symbols in this unit");
    const status = document.createElement("div");
    status.setAttribute("role", "status");
    const list = document.createElement("ul");
    const more = document.createElement("button");
    more.type = "button";
    more.textContent = "Show more symbols";
    outline.append(summary, filter, status, list, more);
    rail.append(outline);
    function resize() { outline.open = wide.matches; }
    resize();
    if (wide.addEventListener) wide.addEventListener("change", resize);
    let matches, shown, active;
    const links = new Map();
    function highlight() {
      if (active) active.removeAttribute("aria-current");
      active = links.get(location.hash);
      if (active) active.setAttribute("aria-current", "location");
    }
    function batch() {
      const start = shown;
      const stop = Math.min(start + 40, matches.length);
      for (; shown < stop; shown++) {
        const entry = matches[shown];
        const row = document.createElement("li");
        const link = document.createElement("a");
        link.href = "#" + entry.article.id;
        link.textContent = entry.name;
        if (repeated.has(entry.name) && entry.code) {
          const signature = document.createElement("small");
          signature.textContent = entry.code;
          link.append(signature);
        }
        links.set(link.hash, link);
        row.append(link);
        list.append(row);
      }
      more.hidden = shown === matches.length;
      status.textContent = matches.length ? (filter.value || !more.hidden ?
        "Showing " + shown + " of " + matches.length : "") : "No matches. Clear the filter to see all symbols.";
      highlight();
      if (start) list.children[start].firstChild.focus();
    }
    function updateOutline() {
      const query = filter.value.trim().toLowerCase();
      matches = query ? entries.filter(entry => entry.key.includes(query)) : entries;
      shown = 0;
      links.clear();
      list.replaceChildren();
      batch();
    }
    filter.addEventListener("input", updateOutline);
    filter.addEventListener("keydown", event => {
      if (event.key === "Escape") {
        event.preventDefault();
        filter.value = "";
        updateOutline();
      } else if (event.key === "ArrowDown" && list.firstChild) {
        event.preventDefault();
        list.firstChild.firstChild.focus();
      }
    });
    more.addEventListener("click", batch);
    list.addEventListener("click", event => {
      if (!wide.matches && event.target.closest("a") && !event.ctrlKey && !event.metaKey && !event.shiftKey)
        outline.open = false;
    });
    window.addEventListener("hashchange", highlight);
    updateOutline();
  }
  setupOutline();
  var directory = document.querySelector("[data-unit-filter]");
  if (directory) {
    directory.hidden = false;
    var rows = document.querySelectorAll(".unit-list li");
    const input = directory.querySelector("input");
    const names = new Map();
    const units = Array.from(rows, function (row) {
      const name = row.querySelector(".unit-link").textContent;
      const group = name.includes(".") ? name.split(".")[0] : "";
      if (group) names.set(group, (names.get(group) || 0) + 1);
      return {row: row, group: group, text: row.querySelector("div").textContent.toLowerCase()};
    });
    const scope = document.createElement("select");
    scope.setAttribute("aria-label", "Unit namespace");
    scope.setAttribute("aria-controls", "units");
    scope.add(new Option("All namespaces", ""));
    names.forEach(function (count, name) {
      if (count > 1 && count < rows.length) scope.add(new Option(name + " (" + count + ")", name));
    });
    if (scope.length > 1) directory.before(scope);
    function filterUnits() {
      const query = input.value.trim().toLowerCase();
      let count = 0;
      units.forEach(function (item) {
        item.row.hidden = (scope.value && item.group !== scope.value) || !item.text.includes(query);
        if (!item.row.hidden) count++;
      });
      document.querySelector("[data-unit-count]").textContent = count ?
        count + " of " + rows.length + " units" : "No matching units. Clear the filters to show all units.";
    }
    input.addEventListener("input", filterUnits);
    scope.addEventListener("change", filterUnits);
    input.addEventListener("keydown", function (event) {
      if (event.key !== "Escape") return;
      event.preventDefault();
      input.value = scope.value = "";
      filterUnits();
    });
    window.addEventListener("pageshow", filterUnits);
  }
  document.querySelectorAll(".prose pre > code.language-pascal").forEach(function (code) {
    var pre = code.parentElement;
    var sample = document.createElement("div");
    sample.className = "code-sample";
    pre.before(sample);
    var tools = document.createElement("div");
    tools.className = "code-tools";
    tools.textContent = "Pascal";
    var copy = document.createElement("button");
    copy.type = "button";
    copy.textContent = "Copy example";
    copy.setAttribute("aria-live", "polite");
    tools.appendChild(copy);
    sample.append(tools, pre);
    pre.tabIndex = 0;
    var reset;
    copy.addEventListener("click", async function () {
      clearTimeout(reset);
      try {
        await navigator.clipboard.writeText(code.textContent);
        copy.textContent = "Copied";
      } catch (error) {
        var range = document.createRange();
        range.selectNodeContents(code);
        var selection = window.getSelection();
        selection.removeAllRanges();
        selection.addRange(range);
        copy.textContent = "Selected for copying";
      }
      reset = setTimeout(function () { copy.textContent = "Copy example"; }, 3000);
    });
  });
  var input = document.querySelector("[data-search-input]");
  if (!input) return;
  var panel = document.querySelector("[data-search-panel]");
  var list = document.querySelector("[data-search-results]");
  var status = document.querySelector("[data-search-status]");
  var unitFilter = document.querySelector("[data-search-unit]");
  var kindFilter = document.querySelector("[data-search-kind]");
  var visibilityFilter = document.querySelector("[data-search-visibility]");
  var documentationFilter = document.querySelector("[data-search-documentation]");
  var filters = [unitFilter, kindFilter, visibilityFilter, documentationFilter];
  var options = panel.querySelector("[data-search-options]");
  var filterCount = panel.querySelector("[data-filter-count]");
  const shortcut = document.createElement("kbd");
  shortcut.className = "search-shortcut";
  shortcut.setAttribute("aria-hidden", "true");
  shortcut.textContent = "/";
  input.setAttribute("aria-keyshortcuts", "/");
  input.after(shortcut);
  var entries = window.PASWEAVE_SEARCH_INDEX || [];
  var root = document.body.dataset.siteRoot || "";
  var hint = document.createElement("p");
  hint.className = "search-status";
  hint.textContent = "Filter signatures with takes:Double or returns:Boolean. Combine both to narrow results.";
  options.append(hint);
  function hasType(value, wanted) {
    return !!wanted && !!value && value.toLowerCase().split(/[^\w.]+/).some(function (part) {
      return part === wanted || part.endsWith("." + wanted);
    });
  }
  function showReferences() {
    var users = new Map();
    entries.forEach(function (item) {
      if (!item.references) return;
      new Set(item.references).forEach(function (id) {
        var target = document.getElementById(id);
        if (!target) return;
        if (!users.has(target)) users.set(target, []);
        users.get(target).push(item);
      });
    });
    users.forEach(function (items, target) {
      var box = document.createElement("details");
      box.className = "signature-users";
      var label = document.createElement("summary");
      label.textContent = "Used by " + items.length + (items.length === 1 ? " declaration" : " declarations");
      box.append(label);
      box.addEventListener("toggle", function () {
        var links = document.createElement("ul");
        items.forEach(function (item) {
          var row = document.createElement("li");
          var link = document.createElement("a");
          link.href = root + item.url;
          link.textContent = item.qualifiedName + (item.signature || "");
          row.append(link);
          links.append(row);
        });
        box.append(links);
      }, { once: true });
      target.append(box);
    });
  }
  if (document.querySelector("article.symbol")) showReferences();
  var resetFilters = document.createElement("button");
  resetFilters.type = "button";
  resetFilters.className = "search-reset";
  resetFilters.textContent = "Clear filters";
  resetFilters.hidden = true;
  status.after(resetFilters);
  var more = document.createElement("button");
  more.type = "button"; more.className = "search-more";
  more.textContent = "Show more results"; more.hidden = true;
  list.after(more);
  resetFilters.addEventListener("click", function () {
    filters.forEach(function (filter) { filter.value = ""; });
    update();
    input.focus();
  });
  function matchEntry(item, tokens) {
    var key = item.searchKey;
    if (!key) {
      var text = [item.qualifiedName, item.signature, item.kind, item.unit].join(" ");
      key = item.searchKey = { name: item.name.toLowerCase(), value: text.toLowerCase(),
        signature: (item.signature || "").toLowerCase(), qualified: item.qualifiedName.toLowerCase(),
        summary: item.summary.toLowerCase() };
    }
    var name = key.name, signature = key.signature, qualified = key.qualified, value = key.value;
    var alias = "";
    var score = item.summary ? 4 : 0;
    var remaining = [];
    for (var token of tokens) {
      if (token.startsWith("takes:")) {
        if (!item.takes || !item.takes.some(function (type) { return hasType(type, token.slice(6)); })) return null;
        continue;
      }
      if (token.startsWith("returns:")) {
        if (!hasType(item.returns, token.slice(8))) return null;
        continue;
      }
      if (name === token) score += 1000;
      else if (qualified === token || qualified.endsWith("." + token)) score += 900;
      else if (name.startsWith(token)) score += 500;
      else if (qualified.includes(token)) score += 220;
      else if (token.includes(".") && item.inheritedBy) {
        var owner = item.inheritedBy.find(function (type) {
          return (type + "." + item.name).toLowerCase().includes(token);
        });
        if (owner) {
          alias = owner + "." + item.name;
          score += 800;
          continue;
        }
      }
      if (signature.includes(token)) score += 120;
      if (!value.includes(token)) remaining.push(token);
    }
    var section = null;
    if (remaining.length) {
      var containsAll = function (lower) {
        return remaining.every(function (term) { return lower.includes(term); });
      };
      if (!containsAll(key.summary)) {
        section = (item.sections || []).find(function (part) {
          return containsAll((part.title + " " + part.text).toLowerCase());
        });
        if (!section) return null;
      }
    }
    return { item: item, score: score, alias: alias, section: section };
  }
  function matchesFilters(item) {
    if (unitFilter.value && item.unit !== unitFilter.value) return false;
    if (kindFilter.value && item.kind !== kindFilter.value) return false;
    if (visibilityFilter.value && item.visibility !== visibilityFilter.value) return false;
    if (documentationFilter.value === "documented" && !item.documented) return false;
    if (documentationFilter.value === "undocumented" && item.documented) return false;
    return true;
  }
  function activeFilters() {
    return filters.filter(function (filter) { return filter.value; }).length;
  }
  function excerpt(node, text, tokens) {
    // Only the visible results need excerpts. Keep the matched text as DOM text.
    var lower = text.toLowerCase();
    var phrase = tokens.join(" ");
    var start = phrase ? lower.indexOf(phrase) : -1;
    var term = phrase;
    if (start < 0) {
      for (var token of tokens) {
        var at = lower.indexOf(token);
        if (at >= 0 && (start < 0 || at < start)) { start = at; term = token; }
      }
    }
    var from = Math.max(0, start - 56);
    var to = Math.min(text.length, Math.max(from + 180, start + term.length));
    if (from && /[\uDC00-\uDFFF]/.test(text[from])) from--;
    if (to < text.length && /[\uDC00-\uDFFF]/.test(text[to])) to++;
    if (from) node.append("…");
    if (start >= 0) {
      node.append(text.slice(from, start));
      var mark = document.createElement("mark");
      mark.textContent = text.slice(start, start + term.length);
      node.append(mark);
      from = start + term.length;
    }
    node.append(text.slice(from, to));
    if (to < text.length) node.append("…");
  }
  function addResult(match, tokens) {
    var item = match.item, section = match.section, alias = match.alias;
    var li = document.createElement("li");
    var link = document.createElement("a");
    link.className = "search-result";
    link.href = root + (section ? item.url.split("#")[0] + "#" + section.anchor : item.url);
    var title = document.createElement("strong");
    var label = alias || item.qualifiedName;
    if (section) title.append(section.title + " · ");
    var parts = label.split(".");
    var name = parts.pop();
    if (parts.length) {
      var scope = document.createElement("bdi");
      parts.forEach(function (part) { scope.append(part + ".", document.createElement("wbr")); });
      title.append(scope);
    }
    title.append(name);
    if (item.signature && !section) {
      var suffix = document.createElement("code");
      var lower = item.signature.toLowerCase();
      var hit = tokens.find(function (token) { return lower.includes(token); });
      if (hit) {
        var at = lower.indexOf(hit);
        var mark = document.createElement("mark");
        mark.textContent = item.signature.slice(at, at + hit.length);
        suffix.append(item.signature.slice(0, at), mark, item.signature.slice(at + hit.length));
      } else suffix.textContent = item.signature;
      title.append(document.createElement("wbr"), suffix);
    }
    var kind = document.createElement("span");
    kind.textContent = item.kind;
    link.appendChild(title);
    link.appendChild(kind);
    if (alias) {
      var origin = document.createElement("small");
      origin.textContent = "Declared by " + item.qualifiedName.slice(0, -item.name.length - 1);
      link.appendChild(origin);
    }
    var preview = section ? section.text : item.summary;
    if (preview) {
      var summary = document.createElement("small");
      excerpt(summary, preview, tokens);
      link.appendChild(summary);
    }
    li.appendChild(link);
    list.appendChild(li);
  }
  function closeSearch() {
    panel.hidden = true;
    input.setAttribute("aria-expanded", "false");
  }
  function openSearch() {
    panel.hidden = false;
    input.setAttribute("aria-expanded", "true");
    if (!input.value.trim() && !activeFilters()) status.textContent = "Type to search or choose filters.";
  }
  function resultLinks() {
    return Array.prototype.slice.call(list.querySelectorAll("a.search-result"));
  }
  function moveResultFocus(current, offset) {
    var links = resultLinks();
    if (!links.length) return;
    var index = links.indexOf(current);
    if (offset === 1 && index === links.length - 1 && !more.hidden) more.focus();
    else links[(index + offset + links.length) % links.length].focus();
  }
  function update() {
    var query = input.value.trim().toLowerCase();
    var count = activeFilters();
    filterCount.textContent = count ? " (" + count + ")" : "";
    resetFilters.hidden = !count; list.replaceChildren();
    more.hidden = true; more.onclick = null; panel.scrollTop = 0;
    if (!query && !count) { closeSearch(); return; }
    var tokens = query.split(/\s+/).filter(Boolean);
    var matches = (count ? entries.filter(matchesFilters) : entries).map(function (item) {
      return matchEntry(item, tokens);
    }).filter(Boolean);
    matches.sort(function (left, right) {
      return right.score - left.score || left.item.qualifiedName.localeCompare(right.item.qualifiedName);
    });
    var shown = 0;
    function showBatch() {
      var start = shown;
      shown = Math.min(start + 24, matches.length);
      for (var i = start; i < shown; i++) addResult(matches[i], tokens);
      more.hidden = shown === matches.length;
      status.textContent = matches.length + (matches.length === 1 ? " result" : " results") +
        (more.hidden ? "" : ", " + shown + " shown");
      if (start) list.children[start].querySelector("a").focus();
    }
    if (matches.length) { more.onclick = showBatch; showBatch(); }
    else status.textContent = count ? "No symbols match the current search and filters. Clear filters to broaden the search." : "No results. Try a shorter name or search by parameter type.";
    panel.hidden = false;
    input.setAttribute("aria-expanded", "true");
  }
  input.addEventListener("input", update);
  input.addEventListener("focus", openSearch);
  input.addEventListener("click", openSearch);
  input.addEventListener("keydown", function (event) {
    if (event.key === "Escape") { event.preventDefault(); closeSearch(); }
    else if (event.key === "ArrowDown") {
      if (panel.hidden) openSearch();
      var links = resultLinks();
      if (links.length) { event.preventDefault(); links[0].focus(); }
    }
  });
  list.addEventListener("click", function (event) {
    var link = event.target.closest("a.search-result");
    if (!link || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    closeSearch();
    if (link.pathname === location.pathname && link.hash) {
      var target = document.getElementById(link.hash.slice(1));
      if (target) {
        target.tabIndex = -1;
        target.focus({ preventScroll: true });
      }
    }
  });
  list.addEventListener("keydown", function (event) {
    var link = event.target.closest("a.search-result");
    if (!link) return;
    if (event.key === "ArrowDown") { event.preventDefault(); moveResultFocus(link, 1); }
    else if (event.key === "ArrowUp") { event.preventDefault(); moveResultFocus(link, -1); }
    else if (event.key === "Escape") { event.preventDefault(); input.focus(); closeSearch(); }
  });
  panel.addEventListener("keydown", function (event) {
    if (event.target === more && event.key === "ArrowUp") {
      event.preventDefault(); list.lastElementChild.querySelector("a").focus();
    }
    if (event.key === "Escape" && !event.target.closest("[data-search-results]")) {
      event.preventDefault(); input.focus(); closeSearch();
    }
  });
  filters.forEach(function (filter) {
    filter.addEventListener("change", update);
  });
  document.addEventListener("keydown", function (event) {
    var tag = document.activeElement && document.activeElement.tagName;
    if (event.key === "/" && tag !== "INPUT" && tag !== "TEXTAREA") {
      event.preventDefault(); input.focus();
    }
  });
  document.addEventListener("click", function (event) {
    if (!event.target.closest("[data-search-container]")) closeSearch();
  });
  var themeControl = document.querySelector("[data-theme-control]");
  if (themeControl) {
    var themeSelect = themeControl.querySelector("[data-theme-select]");
    var currentTheme = document.documentElement.getAttribute("data-theme") || "system";
    if (["system", "light", "dark"].indexOf(currentTheme) < 0) currentTheme = "system";
    if (themeSelect) {
      themeSelect.value = currentTheme;
      themeSelect.addEventListener("change", function () {
        var next = themeSelect.value;
        document.documentElement.setAttribute("data-theme", next);
        try {
          window.localStorage.setItem("pasweave-theme", next);
        } catch (error) {
          /* storage unavailable; keep the choice for this page */
        }
        document.dispatchEvent(new window.CustomEvent("pasweave:themechange", { detail: { theme: next } }));
      });
    }
    themeControl.hidden = false;
  }
  var symbolIndex = document.querySelector("[data-symbol-index]");
  if (symbolIndex) {
    var symbolFilters = Array.prototype.slice.call(symbolIndex.querySelectorAll("[data-symbol-filter]"));
    var symbolEntries = Array.prototype.slice.call(symbolIndex.querySelectorAll("[data-symbol-entry]"));
    var symbolSections = Array.prototype.slice.call(symbolIndex.querySelectorAll("[data-symbol-letter]"));
    var symbolStatus = symbolIndex.querySelector("[data-symbol-status]");
    const narrow = document.createElement("input");
    narrow.type = "search";
    narrow.placeholder = "Name or unit";
    const label = document.createElement("label");
    label.className = "index-query";
    label.textContent = "Filter symbols";
    label.append(narrow);
    const controls = document.createElement("div");
    controls.className = "index-controls";
    const categories = symbolIndex.querySelector(".symbol-filters");
    categories.before(controls);
    controls.append(label, categories);
    const keys = symbolEntries.map(entry => {
      const unit = entry.querySelector(".symbol-index-unit");
      return ((unit ? unit.textContent + "." : "") + entry.querySelector("a").textContent).toLowerCase();
    });
    narrow.addEventListener("input", updateSymbolIndex);
    narrow.addEventListener("keydown", event => {
      if (event.key !== "Escape") return;
      event.preventDefault();
      narrow.value = "";
      updateSymbolIndex();
    });
    function symbolGroups() {
      return symbolFilters.filter(function (filter) { return filter.checked; })
        .map(function (filter) { return filter.value; });
    }
    function updateSymbolIndex() {
      var groups = symbolGroups();
      var visible = 0;
      const query = narrow.value.trim().toLowerCase();
      symbolEntries.forEach(function (entry, i) {
        const shown = groups.includes(entry.dataset.symbolKind) && keys[i].includes(query);
        entry.hidden = !shown;
        if (shown) visible += 1;
      });
      symbolSections.forEach(function (section) {
        var any = section.querySelector("[data-symbol-entry]:not([hidden])");
        section.hidden = !any;
        var jump = symbolIndex.querySelector('.letter-bar a[href="#' + section.id + '"]');
        if (jump) jump.hidden = !any;
      });
      if (symbolStatus) {
        symbolStatus.textContent = !visible ? "No matches. Check the name and categories." : visible + (visible === 1 ? " symbol" : " symbols");
      }
    }
    symbolFilters.forEach(function (filter) {
      filter.addEventListener("change", updateSymbolIndex);
    });
    function applySymbolHash() {
      var hash = window.location.hash.replace(/^#/, "");
      var known = ["types", "routines", "members", "constants", "variables"];
      if (known.indexOf(hash) < 0) return;
      symbolFilters.forEach(function (filter) {
        filter.checked = filter.value === hash;
      });
      updateSymbolIndex();
    }
    applySymbolHash();
    window.addEventListener("hashchange", applySymbolHash);
  }
  var unitSwitcher = document.querySelector("[data-unit-switcher]");
  if (!unitSwitcher) return;
  var unitInput = unitSwitcher.querySelector("[data-unit-switcher-filter]");
  var unitList = unitSwitcher.querySelector("[data-unit-switcher-list]");
  var unitStatus = unitSwitcher.querySelector("[data-unit-switcher-status]");
  var unitSummary = unitSwitcher.querySelector("summary");
  var unitItems = Array.prototype.slice.call(unitList.querySelectorAll("li"));
  function visibleUnitLinks() {
    return unitItems.filter(function (item) { return !item.hidden; })
      .map(function (item) { return item.querySelector("a"); });
  }
  function updateUnitSwitcher() {
    var query = unitInput.value.trim().toLowerCase();
    unitItems.forEach(function (item) {
      var link = item.querySelector("a");
      item.hidden = link.textContent.toLowerCase().indexOf(query) < 0;
    });
    var count = visibleUnitLinks().length;
    unitStatus.textContent = count ? count + (count === 1 ? " unit" : " units") : "No units match “" + unitInput.value.trim() + "”.";
  }
  function moveUnitFocus(current, offset) {
    var links = visibleUnitLinks();
    if (!links.length) return;
    var index = links.indexOf(current);
    links[(index + offset + links.length) % links.length].focus();
  }
  function closeUnitSwitcher() {
    unitSwitcher.open = false;
    unitSummary.focus();
  }
  unitInput.addEventListener("input", updateUnitSwitcher);
  unitInput.addEventListener("keydown", function (event) {
    if (event.key === "ArrowDown") {
      var links = visibleUnitLinks();
      if (links.length) { event.preventDefault(); links[0].focus(); }
    } else if (event.key === "Escape") {
      event.preventDefault(); unitInput.value = ""; updateUnitSwitcher(); closeUnitSwitcher();
    }
  });
  unitList.addEventListener("keydown", function (event) {
    var link = event.target.closest("a");
    if (!link) return;
    if (event.key === "ArrowDown") { event.preventDefault(); moveUnitFocus(link, 1); }
    else if (event.key === "ArrowUp") { event.preventDefault(); moveUnitFocus(link, -1); }
    else if (event.key === "Escape") { event.preventDefault(); closeUnitSwitcher(); }
  });
  unitSwitcher.addEventListener("toggle", function () {
    if (unitSwitcher.open) unitInput.focus();
  });
}());
