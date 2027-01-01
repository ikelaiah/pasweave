unit PasWeave.Render.HTML.Scripts;

{$mode objfpc}{$H+}{$J+}
{$codepage utf8}

interface

function HTMLThemeBootstrap: UTF8String;
function HTMLApplicationScript: UTF8String;
function HTMLMathScript: UTF8String;
function HTMLDiagramScript: UTF8String;

implementation

uses
  Classes, SysUtils, PasWeave.Render.Support;

function HTMLThemeBootstrap: UTF8String;
begin
  Result := '';
  AppendLine(Result, '(function () {');
  AppendLine(Result, '  "use strict";');
  AppendLine(Result, '  var stored = null;');
  AppendLine(Result, '  try {');
  AppendLine(Result, '    stored = window.localStorage.getItem("pasweave-theme");');
  AppendLine(Result, '  } catch (error) {');
  AppendLine(Result, '    stored = null;');
  AppendLine(Result, '  }');
  AppendLine(Result, '  var theme = "system";');
  AppendLine(Result, '  if (stored === "system" || stored === "light" || ' +
    'stored === "dark") {');
  AppendLine(Result, '    theme = stored;');
  AppendLine(Result, '  }');
  AppendLine(Result, '  document.documentElement.setAttribute("data-theme", theme);');
  AppendLine(Result, '}());');
end;

function HTMLApplicationScript: UTF8String;
begin
  Result := '';
  AppendLine(Result, '(function () {');
  AppendLine(Result, '  "use strict";');
  AppendLine(Result, '  function setupOutline() {');
  AppendLine(Result, '    const rail = document.querySelector(".unit-navigation");');
  AppendLine(Result, '    const articles = Array.from(document.querySelectorAll("article.symbol[id]"));');
  AppendLine(Result, '    if (!rail || !articles.length) return;');
  AppendLine(Result, '    const wide = window.matchMedia("(min-width: 1000px)");');
  AppendLine(Result, '    const unit = document.querySelector(".unit-heading h1").textContent + ".";');
  AppendLine(Result, '    const entries = articles.map(article => {');
  AppendLine(Result, '      const full = article.querySelector("h3").textContent;');
  AppendLine(Result, '      const name = full.startsWith(unit) ? full.slice(unit.length) : full;');
  AppendLine(Result, '      const signature = article.querySelector(".declaration");');
  AppendLine(Result, '      const code = signature ? signature.textContent.trim() : "";');
  AppendLine(Result, '      return {article, name, code, key: (name + " " + code).toLowerCase()};');
  AppendLine(Result, '    });');
  AppendLine(Result, '    const names = new Set(), repeated = new Set();');
  AppendLine(Result, '    for (const entry of entries) {');
  AppendLine(Result, '      if (names.has(entry.name)) repeated.add(entry.name);');
  AppendLine(Result, '      names.add(entry.name);');
  AppendLine(Result, '    }');
  AppendLine(Result, '    const outline = document.createElement("details");');
  AppendLine(Result, '    outline.className = "unit-outline";');
  AppendLine(Result, '    const summary = document.createElement("summary");');
  AppendLine(Result, '    summary.textContent = "Symbols in this unit (" + entries.length + ")";');
  AppendLine(Result, '    const filter = document.createElement("input");');
  AppendLine(Result, '    filter.type = "search";');
  AppendLine(Result, '    filter.placeholder = "Filter by name or type";');
  AppendLine(Result, '    filter.setAttribute("aria-label", "Filter symbols in this unit");');
  AppendLine(Result, '    const status = document.createElement("div");');
  AppendLine(Result, '    status.setAttribute("role", "status");');
  AppendLine(Result, '    const list = document.createElement("ul");');
  AppendLine(Result, '    const more = document.createElement("button");');
  AppendLine(Result, '    more.type = "button";');
  AppendLine(Result, '    more.textContent = "Show more symbols";');
  AppendLine(Result, '    outline.append(summary, filter, status, list, more);');
  AppendLine(Result, '    rail.append(outline);');
  AppendLine(Result, '    function resize() { outline.open = wide.matches; }');
  AppendLine(Result, '    resize();');
  AppendLine(Result, '    if (wide.addEventListener) wide.addEventListener("change", resize);');
  AppendLine(Result, '    let matches, shown, active;');
  AppendLine(Result, '    const links = new Map();');
  AppendLine(Result, '    function highlight() {');
  AppendLine(Result, '      if (active) active.removeAttribute("aria-current");');
  AppendLine(Result, '      active = links.get(location.hash);');
  AppendLine(Result, '      if (active) active.setAttribute("aria-current", "location");');
  AppendLine(Result, '    }');
  AppendLine(Result, '    function batch() {');
  AppendLine(Result, '      const start = shown;');
  AppendLine(Result, '      const stop = Math.min(start + 40, matches.length);');
  AppendLine(Result, '      for (; shown < stop; shown++) {');
  AppendLine(Result, '        const entry = matches[shown];');
  AppendLine(Result, '        const row = document.createElement("li");');
  AppendLine(Result, '        const link = document.createElement("a");');
  AppendLine(Result, '        link.href = "#" + entry.article.id;');
  AppendLine(Result, '        link.textContent = entry.name;');
  AppendLine(Result, '        if (repeated.has(entry.name) && entry.code) {');
  AppendLine(Result, '          const signature = document.createElement("small");');
  AppendLine(Result, '          signature.textContent = entry.code;');
  AppendLine(Result, '          link.append(signature);');
  AppendLine(Result, '        }');
  AppendLine(Result, '        links.set(link.hash, link);');
  AppendLine(Result, '        row.append(link);');
  AppendLine(Result, '        list.append(row);');
  AppendLine(Result, '      }');
  AppendLine(Result, '      more.hidden = shown === matches.length;');
  AppendLine(Result, '      status.textContent = matches.length ? (filter.value || !more.hidden ?');
  AppendLine(Result, '        "Showing " + shown + " of " + matches.length : "") : "No matches. Clear the filter to see all symbols.";');
  AppendLine(Result, '      highlight();');
  AppendLine(Result, '      if (start) list.children[start].firstChild.focus();');
  AppendLine(Result, '    }');
  AppendLine(Result, '    function updateOutline() {');
  AppendLine(Result, '      const query = filter.value.trim().toLowerCase();');
  AppendLine(Result, '      matches = query ? entries.filter(entry => entry.key.includes(query)) : entries;');
  AppendLine(Result, '      shown = 0;');
  AppendLine(Result, '      links.clear();');
  AppendLine(Result, '      list.replaceChildren();');
  AppendLine(Result, '      batch();');
  AppendLine(Result, '    }');
  AppendLine(Result, '    filter.addEventListener("input", updateOutline);');
  AppendLine(Result, '    filter.addEventListener("keydown", event => {');
  AppendLine(Result, '      if (event.key === "Escape") {');
  AppendLine(Result, '        event.preventDefault();');
  AppendLine(Result, '        filter.value = "";');
  AppendLine(Result, '        updateOutline();');
  AppendLine(Result, '      } else if (event.key === "ArrowDown" && list.firstChild) {');
  AppendLine(Result, '        event.preventDefault();');
  AppendLine(Result, '        list.firstChild.firstChild.focus();');
  AppendLine(Result, '      }');
  AppendLine(Result, '    });');
  AppendLine(Result, '    more.addEventListener("click", batch);');
  AppendLine(Result, '    list.addEventListener("click", event => {');
  AppendLine(Result, '      if (!wide.matches && event.target.closest("a") && !event.ctrlKey && !event.metaKey && !event.shiftKey)');
  AppendLine(Result, '        outline.open = false;');
  AppendLine(Result, '    });');
  AppendLine(Result, '    window.addEventListener("hashchange", highlight);');
  AppendLine(Result, '    updateOutline();');
  AppendLine(Result, '  }');
  AppendLine(Result, '  setupOutline();');
  AppendLine(Result, '  var directory = document.querySelector("[data-unit-filter]");');
  AppendLine(Result, '  if (directory) {');
  AppendLine(Result, '    directory.hidden = false;');
  AppendLine(Result, '    var rows = document.querySelectorAll(".unit-list li");');
  AppendLine(Result, '    const input = directory.querySelector("input");');
  AppendLine(Result, '    const names = new Map();');
  AppendLine(Result, '    const units = Array.from(rows, function (row) {');
  AppendLine(Result, '      const name = row.querySelector(".unit-link").textContent;');
  AppendLine(Result, '      const group = name.includes(".") ? name.split(".")[0] : "";');
  AppendLine(Result, '      if (group) names.set(group, (names.get(group) || 0) + 1);');
  AppendLine(Result, '      return {row: row, group: group, text: row.querySelector("div").textContent.toLowerCase()};');
  AppendLine(Result, '    });');
  AppendLine(Result, '    const scope = document.createElement("select");');
  AppendLine(Result, '    scope.setAttribute("aria-label", "Unit namespace");');
  AppendLine(Result, '    scope.setAttribute("aria-controls", "units");');
  AppendLine(Result, '    scope.add(new Option("All namespaces", ""));');
  AppendLine(Result, '    names.forEach(function (count, name) {');
  AppendLine(Result, '      if (count > 1 && count < rows.length) scope.add(new Option(name + " (" + count + ")", name));');
  AppendLine(Result, '    });');
  AppendLine(Result, '    if (scope.length > 1) directory.before(scope);');
  AppendLine(Result, '    function filterUnits() {');
  AppendLine(Result, '      const query = input.value.trim().toLowerCase();');
  AppendLine(Result, '      let count = 0;');
  AppendLine(Result, '      units.forEach(function (item) {');
  AppendLine(Result, '        item.row.hidden = (scope.value && item.group !== scope.value) || !item.text.includes(query);');
  AppendLine(Result, '        if (!item.row.hidden) count++;');
  AppendLine(Result, '      });');
  AppendLine(Result, '      document.querySelector("[data-unit-count]").textContent = count ?');
  AppendLine(Result, '        count + " of " + rows.length + " units" : "No matching units. Clear the filters to show all units.";');
  AppendLine(Result, '    }');
  AppendLine(Result, '    input.addEventListener("input", filterUnits);');
  AppendLine(Result, '    scope.addEventListener("change", filterUnits);');
  AppendLine(Result, '    input.addEventListener("keydown", function (event) {');
  AppendLine(Result, '      if (event.key !== "Escape") return;');
  AppendLine(Result, '      event.preventDefault();');
  AppendLine(Result, '      input.value = scope.value = "";');
  AppendLine(Result, '      filterUnits();');
  AppendLine(Result, '    });');
  AppendLine(Result, '    window.addEventListener("pageshow", filterUnits);');
  AppendLine(Result, '  }');
  AppendLine(Result, '  document.querySelectorAll(".prose pre > code.language-pascal").forEach(function (code) {');
  AppendLine(Result, '    var pre = code.parentElement;');
  AppendLine(Result, '    var sample = document.createElement("div");');
  AppendLine(Result, '    sample.className = "code-sample";');
  AppendLine(Result, '    pre.before(sample);');
  AppendLine(Result, '    var tools = document.createElement("div");');
  AppendLine(Result, '    tools.className = "code-tools";');
  AppendLine(Result, '    tools.textContent = "Pascal";');
  AppendLine(Result, '    var copy = document.createElement("button");');
  AppendLine(Result, '    copy.type = "button";');
  AppendLine(Result, '    copy.textContent = "Copy example";');
  AppendLine(Result, '    copy.setAttribute("aria-live", "polite");');
  AppendLine(Result, '    tools.appendChild(copy);');
  AppendLine(Result, '    sample.append(tools, pre);');
  AppendLine(Result, '    pre.tabIndex = 0;');
  AppendLine(Result, '    var reset;');
  AppendLine(Result, '    copy.addEventListener("click", async function () {');
  AppendLine(Result, '      clearTimeout(reset);');
  AppendLine(Result, '      try {');
  AppendLine(Result, '        await navigator.clipboard.writeText(code.textContent);');
  AppendLine(Result, '        copy.textContent = "Copied";');
  AppendLine(Result, '      } catch (error) {');
  AppendLine(Result, '        var range = document.createRange();');
  AppendLine(Result, '        range.selectNodeContents(code);');
  AppendLine(Result, '        var selection = window.getSelection();');
  AppendLine(Result, '        selection.removeAllRanges();');
  AppendLine(Result, '        selection.addRange(range);');
  AppendLine(Result, '        copy.textContent = "Selected for copying";');
  AppendLine(Result, '      }');
  AppendLine(Result, '      reset = setTimeout(function () { copy.textContent = "Copy example"; }, 3000);');
  AppendLine(Result, '    });');
  AppendLine(Result, '  });');
  AppendLine(Result, '  var input = document.querySelector("[data-search-input]");');
  AppendLine(Result, '  if (!input) return;');
  AppendLine(Result, '  var panel = document.querySelector("[data-search-panel]");');
  AppendLine(Result, '  var list = document.querySelector("[data-search-results]");');
  AppendLine(Result, '  var status = document.querySelector("[data-search-status]");');
  AppendLine(Result, '  var unitFilter = document.querySelector("[data-search-unit]");');
  AppendLine(Result, '  var kindFilter = document.querySelector("[data-search-kind]");');
  AppendLine(Result, '  var visibilityFilter = document.querySelector("[data-search-visibility]");');
  AppendLine(Result, '  var documentationFilter = document.querySelector("[data-search-documentation]");');
  AppendLine(Result, '  var filters = [unitFilter, kindFilter, visibilityFilter, documentationFilter];');
  AppendLine(Result, '  var options = panel.querySelector("[data-search-options]");');
  AppendLine(Result, '  var filterCount = panel.querySelector("[data-filter-count]");');
  AppendLine(Result, '  const shortcut = document.createElement("kbd");');
  AppendLine(Result, '  shortcut.className = "search-shortcut";');
  AppendLine(Result, '  shortcut.setAttribute("aria-hidden", "true");');
  AppendLine(Result, '  shortcut.textContent = "/";');
  AppendLine(Result, '  input.setAttribute("aria-keyshortcuts", "/");');
  AppendLine(Result, '  input.after(shortcut);');
  AppendLine(Result, '  var entries = window.PASWEAVE_SEARCH_INDEX || [];');
  AppendLine(Result, '  var root = document.body.dataset.siteRoot || "";');
  AppendLine(Result, '  var hint = document.createElement("p");');
  AppendLine(Result, '  hint.className = "search-status";');
  AppendLine(Result, '  hint.textContent = "Filter signatures with takes:Double or returns:Boolean. Combine both to narrow results.";');
  AppendLine(Result, '  options.append(hint);');
  AppendLine(Result, '  function hasType(value, wanted) {');
  AppendLine(Result, '    return !!wanted && !!value && value.toLowerCase().split(/[^\w.]+/).some(function (part) {');
  AppendLine(Result, '      return part === wanted || part.endsWith("." + wanted);');
  AppendLine(Result, '    });');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function showReferences() {');
  AppendLine(Result, '    var users = new Map();');
  AppendLine(Result, '    entries.forEach(function (item) {');
  AppendLine(Result, '      if (!item.references) return;');
  AppendLine(Result, '      new Set(item.references).forEach(function (id) {');
  AppendLine(Result, '        var target = document.getElementById(id);');
  AppendLine(Result, '        if (!target) return;');
  AppendLine(Result, '        if (!users.has(target)) users.set(target, []);');
  AppendLine(Result, '        users.get(target).push(item);');
  AppendLine(Result, '      });');
  AppendLine(Result, '    });');
  AppendLine(Result, '    users.forEach(function (items, target) {');
  AppendLine(Result, '      var box = document.createElement("details");');
  AppendLine(Result, '      box.className = "signature-users";');
  AppendLine(Result, '      var label = document.createElement("summary");');
  AppendLine(Result, '      label.textContent = "Used by " + items.length + (items.length === 1 ? " declaration" : " declarations");');
  AppendLine(Result, '      box.append(label);');
  AppendLine(Result, '      box.addEventListener("toggle", function () {');
  AppendLine(Result, '        var links = document.createElement("ul");');
  AppendLine(Result, '        items.forEach(function (item) {');
  AppendLine(Result, '          var row = document.createElement("li");');
  AppendLine(Result, '          var link = document.createElement("a");');
  AppendLine(Result, '          link.href = root + item.url;');
  AppendLine(Result, '          link.textContent = item.qualifiedName + (item.signature || "");');
  AppendLine(Result, '          row.append(link);');
  AppendLine(Result, '          links.append(row);');
  AppendLine(Result, '        });');
  AppendLine(Result, '        box.append(links);');
  AppendLine(Result, '      }, { once: true });');
  AppendLine(Result, '      target.append(box);');
  AppendLine(Result, '    });');
  AppendLine(Result, '  }');
  AppendLine(Result, '  if (document.querySelector("article.symbol")) showReferences();');
  AppendLine(Result, '  var resetFilters = document.createElement("button");');
  AppendLine(Result, '  resetFilters.type = "button";');
  AppendLine(Result, '  resetFilters.className = "search-reset";');
  AppendLine(Result, '  resetFilters.textContent = "Clear filters";');
  AppendLine(Result, '  resetFilters.hidden = true;');
  AppendLine(Result, '  status.after(resetFilters);');
  AppendLine(Result, '  var more = document.createElement("button");');
  AppendLine(Result, '  more.type = "button"; more.className = "search-more";');
  AppendLine(Result, '  more.textContent = "Show more results"; more.hidden = true;');
  AppendLine(Result, '  list.after(more);');
  AppendLine(Result, '  resetFilters.addEventListener("click", function () {');
  AppendLine(Result, '    filters.forEach(function (filter) { filter.value = ""; });');
  AppendLine(Result, '    update();');
  AppendLine(Result, '    input.focus();');
  AppendLine(Result, '  });');
  AppendLine(Result, '  function matchEntry(item, tokens) {');
  AppendLine(Result, '    var key = item.searchKey;');
  AppendLine(Result, '    if (!key) {');
  AppendLine(Result, '      var text = [item.qualifiedName, item.signature, item.kind, item.unit].join(" ");');
  AppendLine(Result, '      key = item.searchKey = { name: item.name.toLowerCase(), value: text.toLowerCase(),');
  AppendLine(Result, '        signature: (item.signature || "").toLowerCase(), qualified: item.qualifiedName.toLowerCase(),');
  AppendLine(Result, '        summary: item.summary.toLowerCase() };');
  AppendLine(Result, '    }');
  AppendLine(Result, '    var name = key.name, signature = key.signature, qualified = key.qualified, value = key.value;');
  AppendLine(Result, '    var alias = "";');
  AppendLine(Result, '    var score = item.summary ? 4 : 0;');
  AppendLine(Result, '    var remaining = [];');
  AppendLine(Result, '    for (var token of tokens) {');
  AppendLine(Result, '      if (token.startsWith("takes:")) {');
  AppendLine(Result, '        if (!item.takes || !item.takes.some(function (type) { return hasType(type, token.slice(6)); })) return null;');
  AppendLine(Result, '        continue;');
  AppendLine(Result, '      }');
  AppendLine(Result, '      if (token.startsWith("returns:")) {');
  AppendLine(Result, '        if (!hasType(item.returns, token.slice(8))) return null;');
  AppendLine(Result, '        continue;');
  AppendLine(Result, '      }');
  AppendLine(Result, '      if (name === token) score += 1000;');
  AppendLine(Result, '      else if (qualified === token || qualified.endsWith("." + token)) score += 900;');
  AppendLine(Result, '      else if (name.startsWith(token)) score += 500;');
  AppendLine(Result, '      else if (qualified.includes(token)) score += 220;');
  AppendLine(Result, '      else if (token.includes(".") && item.inheritedBy) {');
  AppendLine(Result, '        var owner = item.inheritedBy.find(function (type) {');
  AppendLine(Result, '          return (type + "." + item.name).toLowerCase().includes(token);');
  AppendLine(Result, '        });');
  AppendLine(Result, '        if (owner) {');
  AppendLine(Result, '          alias = owner + "." + item.name;');
  AppendLine(Result, '          score += 800;');
  AppendLine(Result, '          continue;');
  AppendLine(Result, '        }');
  AppendLine(Result, '      }');
  AppendLine(Result, '      if (signature.includes(token)) score += 120;');
  AppendLine(Result, '      if (!value.includes(token)) remaining.push(token);');
  AppendLine(Result, '    }');
  AppendLine(Result, '    var section = null;');
  AppendLine(Result, '    if (remaining.length) {');
  AppendLine(Result, '      var containsAll = function (lower) {');
  AppendLine(Result, '        return remaining.every(function (term) { return lower.includes(term); });');
  AppendLine(Result, '      };');
  AppendLine(Result, '      if (!containsAll(key.summary)) {');
  AppendLine(Result, '        section = (item.sections || []).find(function (part) {');
  AppendLine(Result, '          return containsAll((part.title + " " + part.text).toLowerCase());');
  AppendLine(Result, '        });');
  AppendLine(Result, '        if (!section) return null;');
  AppendLine(Result, '      }');
  AppendLine(Result, '    }');
  AppendLine(Result, '    return { item: item, score: score, alias: alias, section: section };');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function matchesFilters(item) {');
  AppendLine(Result, '    if (unitFilter.value && item.unit !== unitFilter.value) return false;');
  AppendLine(Result, '    if (kindFilter.value && item.kind !== kindFilter.value) return false;');
  AppendLine(Result, '    if (visibilityFilter.value && item.visibility !== visibilityFilter.value) return false;');
  AppendLine(Result, '    if (documentationFilter.value === "documented" && !item.documented) return false;');
  AppendLine(Result, '    if (documentationFilter.value === "undocumented" && item.documented) return false;');
  AppendLine(Result, '    return true;');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function activeFilters() {');
  AppendLine(Result, '    return filters.filter(function (filter) { return filter.value; }).length;');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function excerpt(node, text, tokens) {');
  AppendLine(Result, '    // Only the visible results need excerpts. Keep the matched text as DOM text.');
  AppendLine(Result, '    var lower = text.toLowerCase();');
  AppendLine(Result, '    var phrase = tokens.join(" ");');
  AppendLine(Result, '    var start = phrase ? lower.indexOf(phrase) : -1;');
  AppendLine(Result, '    var term = phrase;');
  AppendLine(Result, '    if (start < 0) {');
  AppendLine(Result, '      for (var token of tokens) {');
  AppendLine(Result, '        var at = lower.indexOf(token);');
  AppendLine(Result, '        if (at >= 0 && (start < 0 || at < start)) { start = at; term = token; }');
  AppendLine(Result, '      }');
  AppendLine(Result, '    }');
  AppendLine(Result, '    var from = Math.max(0, start - 56);');
  AppendLine(Result, '    var to = Math.min(text.length, Math.max(from + 180, start + term.length));');
  AppendLine(Result, '    if (from && /[\uDC00-\uDFFF]/.test(text[from])) from--;');
  AppendLine(Result, '    if (to < text.length && /[\uDC00-\uDFFF]/.test(text[to])) to++;');
  AppendLine(Result, '    if (from) node.append("…");');
  AppendLine(Result, '    if (start >= 0) {');
  AppendLine(Result, '      node.append(text.slice(from, start));');
  AppendLine(Result, '      var mark = document.createElement("mark");');
  AppendLine(Result, '      mark.textContent = text.slice(start, start + term.length);');
  AppendLine(Result, '      node.append(mark);');
  AppendLine(Result, '      from = start + term.length;');
  AppendLine(Result, '    }');
  AppendLine(Result, '    node.append(text.slice(from, to));');
  AppendLine(Result, '    if (to < text.length) node.append("…");');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function addResult(match, tokens) {');
  AppendLine(Result, '    var item = match.item, section = match.section, alias = match.alias;');
  AppendLine(Result, '    var li = document.createElement("li");');
  AppendLine(Result, '    var link = document.createElement("a");');
  AppendLine(Result, '    link.className = "search-result";');
  AppendLine(Result, '    link.href = root + (section ? item.url.split("#")[0] + "#" + section.anchor : item.url);');
  AppendLine(Result, '    var title = document.createElement("strong");');
  AppendLine(Result, '    var label = alias || item.qualifiedName;');
  AppendLine(Result, '    if (section) title.append(section.title + " · ");');
  AppendLine(Result, '    var parts = label.split(".");');
  AppendLine(Result, '    var name = parts.pop();');
  AppendLine(Result, '    if (parts.length) {');
  AppendLine(Result, '      var scope = document.createElement("bdi");');
  AppendLine(Result, '      parts.forEach(function (part) { scope.append(part + ".", document.createElement("wbr")); });');
  AppendLine(Result, '      title.append(scope);');
  AppendLine(Result, '    }');
  AppendLine(Result, '    title.append(name);');
  AppendLine(Result, '    if (item.signature && !section) {');
  AppendLine(Result, '      var suffix = document.createElement("code");');
  AppendLine(Result, '      var lower = item.signature.toLowerCase();');
  AppendLine(Result, '      var hit = tokens.find(function (token) { return lower.includes(token); });');
  AppendLine(Result, '      if (hit) {');
  AppendLine(Result, '        var at = lower.indexOf(hit);');
  AppendLine(Result, '        var mark = document.createElement("mark");');
  AppendLine(Result, '        mark.textContent = item.signature.slice(at, at + hit.length);');
  AppendLine(Result, '        suffix.append(item.signature.slice(0, at), mark, item.signature.slice(at + hit.length));');
  AppendLine(Result, '      } else suffix.textContent = item.signature;');
  AppendLine(Result, '      title.append(document.createElement("wbr"), suffix);');
  AppendLine(Result, '    }');
  AppendLine(Result, '    var kind = document.createElement("span");');
  AppendLine(Result, '    kind.textContent = item.kind;');
  AppendLine(Result, '    link.appendChild(title);');
  AppendLine(Result, '    link.appendChild(kind);');
  AppendLine(Result, '    if (alias) {');
  AppendLine(Result, '      var origin = document.createElement("small");');
  AppendLine(Result, '      origin.textContent = "Declared by " + item.qualifiedName.slice(0, -item.name.length - 1);');
  AppendLine(Result, '      link.appendChild(origin);');
  AppendLine(Result, '    }');
  AppendLine(Result, '    var preview = section ? section.text : item.summary;');
  AppendLine(Result, '    if (preview) {');
  AppendLine(Result, '      var summary = document.createElement("small");');
  AppendLine(Result, '      excerpt(summary, preview, tokens);');
  AppendLine(Result, '      link.appendChild(summary);');
  AppendLine(Result, '    }');
  AppendLine(Result, '    li.appendChild(link);');
  AppendLine(Result, '    list.appendChild(li);');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function closeSearch() {');
  AppendLine(Result, '    panel.hidden = true;');
  AppendLine(Result, '    input.setAttribute("aria-expanded", "false");');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function openSearch() {');
  AppendLine(Result, '    panel.hidden = false;');
  AppendLine(Result, '    input.setAttribute("aria-expanded", "true");');
  AppendLine(Result, '    if (!input.value.trim() && !activeFilters()) status.textContent = "Type to search or choose filters.";');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function resultLinks() {');
  AppendLine(Result, '    return Array.prototype.slice.call(list.querySelectorAll("a.search-result"));');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function moveResultFocus(current, offset) {');
  AppendLine(Result, '    var links = resultLinks();');
  AppendLine(Result, '    if (!links.length) return;');
  AppendLine(Result, '    var index = links.indexOf(current);');
  AppendLine(Result, '    if (offset === 1 && index === links.length - 1 && !more.hidden) more.focus();');
  AppendLine(Result, '    else links[(index + offset + links.length) % links.length].focus();');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function update() {');
  AppendLine(Result, '    var query = input.value.trim().toLowerCase();');
  AppendLine(Result, '    var count = activeFilters();');
  AppendLine(Result, '    filterCount.textContent = count ? " (" + count + ")" : "";');
  AppendLine(Result, '    resetFilters.hidden = !count; list.replaceChildren();');
  AppendLine(Result, '    more.hidden = true; more.onclick = null; panel.scrollTop = 0;');
  AppendLine(Result, '    if (!query && !count) { closeSearch(); return; }');
  AppendLine(Result, '    var tokens = query.split(/\s+/).filter(Boolean);');
  AppendLine(Result, '    var matches = (count ? entries.filter(matchesFilters) : entries).map(function (item) {');
  AppendLine(Result, '      return matchEntry(item, tokens);');
  AppendLine(Result, '    }).filter(Boolean);');
  AppendLine(Result, '    matches.sort(function (left, right) {');
  AppendLine(Result, '      return right.score - left.score || ' +
    'left.item.qualifiedName.localeCompare(right.item.qualifiedName);');
  AppendLine(Result, '    });');
  AppendLine(Result, '    var shown = 0;');
  AppendLine(Result, '    function showBatch() {');
  AppendLine(Result, '      var start = shown;');
  AppendLine(Result, '      shown = Math.min(start + 24, matches.length);');
  AppendLine(Result, '      for (var i = start; i < shown; i++) addResult(matches[i], tokens);');
  AppendLine(Result, '      more.hidden = shown === matches.length;');
  AppendLine(Result, '      status.textContent = matches.length + (matches.length === 1 ? " result" : " results") +');
  AppendLine(Result, '        (more.hidden ? "" : ", " + shown + " shown");');
  AppendLine(Result, '      if (start) list.children[start].querySelector("a").focus();');
  AppendLine(Result, '    }');
  AppendLine(Result, '    if (matches.length) { more.onclick = showBatch; showBatch(); }');
  AppendLine(Result, '    else status.textContent = count ? "No symbols match the current search and filters. Clear filters to broaden the search." : "No results. Try a shorter name or search by parameter type.";');
  AppendLine(Result, '    panel.hidden = false;');
  AppendLine(Result, '    input.setAttribute("aria-expanded", "true");');
  AppendLine(Result, '  }');
  AppendLine(Result, '  input.addEventListener("input", update);');
  AppendLine(Result, '  input.addEventListener("focus", openSearch);');
  AppendLine(Result, '  input.addEventListener("click", openSearch);');
  AppendLine(Result, '  input.addEventListener("keydown", function (event) {');
  AppendLine(Result, '    if (event.key === "Escape") { event.preventDefault(); closeSearch(); }');
  AppendLine(Result, '    else if (event.key === "ArrowDown") {');
  AppendLine(Result, '      if (panel.hidden) openSearch();');
  AppendLine(Result, '      var links = resultLinks();');
  AppendLine(Result, '      if (links.length) { event.preventDefault(); links[0].focus(); }');
  AppendLine(Result, '    }');
  AppendLine(Result, '  });');
  AppendLine(Result, '  list.addEventListener("click", function (event) {');
  AppendLine(Result, '    var link = event.target.closest("a.search-result");');
  AppendLine(Result, '    if (!link || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;');
  AppendLine(Result, '    closeSearch();');
  AppendLine(Result, '    if (link.pathname === location.pathname && link.hash) {');
  AppendLine(Result, '      var target = document.getElementById(link.hash.slice(1));');
  AppendLine(Result, '      if (target) {');
  AppendLine(Result, '        target.tabIndex = -1;');
  AppendLine(Result, '        target.focus({ preventScroll: true });');
  AppendLine(Result, '      }');
  AppendLine(Result, '    }');
  AppendLine(Result, '  });');
  AppendLine(Result, '  list.addEventListener("keydown", function (event) {');
  AppendLine(Result, '    var link = event.target.closest("a.search-result");');
  AppendLine(Result, '    if (!link) return;');
  AppendLine(Result, '    if (event.key === "ArrowDown") { event.preventDefault(); moveResultFocus(link, 1); }');
  AppendLine(Result, '    else if (event.key === "ArrowUp") { event.preventDefault(); moveResultFocus(link, -1); }');
  AppendLine(Result, '    else if (event.key === "Escape") { event.preventDefault(); input.focus(); closeSearch(); }');
  AppendLine(Result, '  });');
  AppendLine(Result, '  panel.addEventListener("keydown", function (event) {');
  AppendLine(Result, '    if (event.target === more && event.key === "ArrowUp") {');
  AppendLine(Result, '      event.preventDefault(); list.lastElementChild.querySelector("a").focus();');
  AppendLine(Result, '    }');
  AppendLine(Result, '    if (event.key === "Escape" && !event.target.closest("[data-search-results]")) {');
  AppendLine(Result, '      event.preventDefault(); input.focus(); closeSearch();');
  AppendLine(Result, '    }');
  AppendLine(Result, '  });');
  AppendLine(Result, '  filters.forEach(function (filter) {');
  AppendLine(Result, '    filter.addEventListener("change", update);');
  AppendLine(Result, '  });');
  AppendLine(Result, '  document.addEventListener("keydown", function (event) {');
  AppendLine(Result, '    var tag = document.activeElement && document.activeElement.tagName;');
  AppendLine(Result, '    if (event.key === "/" && tag !== "INPUT" && tag !== "TEXTAREA") {');
  AppendLine(Result, '      event.preventDefault(); input.focus();');
  AppendLine(Result, '    }');
  AppendLine(Result, '  });');
  AppendLine(Result, '  document.addEventListener("click", function (event) {');
  AppendLine(Result, '    if (!event.target.closest("[data-search-container]")) closeSearch();');
  AppendLine(Result, '  });');
  AppendLine(Result, '  var themeControl = document.querySelector(' +
    '"[data-theme-control]");');
  AppendLine(Result, '  if (themeControl) {');
  AppendLine(Result, '    var themeSelect = themeControl.querySelector(' +
    '"[data-theme-select]");');
  AppendLine(Result, '    var currentTheme = ' +
    'document.documentElement.getAttribute("data-theme") || "system";');
  AppendLine(Result, '    if (["system", "light", "dark"].indexOf(' +
    'currentTheme) < 0) currentTheme = "system";');
  AppendLine(Result, '    if (themeSelect) {');
  AppendLine(Result, '      themeSelect.value = currentTheme;');
  AppendLine(Result, '      themeSelect.addEventListener("change", function () {');
  AppendLine(Result, '        var next = themeSelect.value;');
  AppendLine(Result, '        document.documentElement.setAttribute(' +
    '"data-theme", next);');
  AppendLine(Result, '        try {');
  AppendLine(Result, '          window.localStorage.setItem(' +
    '"pasweave-theme", next);');
  AppendLine(Result, '        } catch (error) {');
  AppendLine(Result, '          /* storage unavailable; keep the choice for ' +
    'this page */');
  AppendLine(Result, '        }');
  AppendLine(Result, '        document.dispatchEvent(new window.CustomEvent(' +
    '"pasweave:themechange", { detail: { theme: next } }));');
  AppendLine(Result, '      });');
  AppendLine(Result, '    }');
  AppendLine(Result, '    themeControl.hidden = false;');
  AppendLine(Result, '  }');
  AppendLine(Result, '  var symbolIndex = document.querySelector(' +
    '"[data-symbol-index]");');
  AppendLine(Result, '  if (symbolIndex) {');
  AppendLine(Result, '    var symbolFilters = Array.prototype.slice.call(' +
    'symbolIndex.querySelectorAll("[data-symbol-filter]"));');
  AppendLine(Result, '    var symbolEntries = Array.prototype.slice.call(' +
    'symbolIndex.querySelectorAll("[data-symbol-entry]"));');
  AppendLine(Result, '    var symbolSections = Array.prototype.slice.call(' +
    'symbolIndex.querySelectorAll("[data-symbol-letter]"));');
  AppendLine(Result, '    var symbolStatus = symbolIndex.querySelector(' +
    '"[data-symbol-status]");');
  AppendLine(Result, '    const narrow = document.createElement("input");');
  AppendLine(Result, '    narrow.type = "search";');
  AppendLine(Result, '    narrow.placeholder = "Name or unit";');
  AppendLine(Result, '    const label = document.createElement("label");');
  AppendLine(Result, '    label.className = "index-query";');
  AppendLine(Result, '    label.textContent = "Filter symbols";');
  AppendLine(Result, '    label.append(narrow);');
  AppendLine(Result, '    const controls = document.createElement("div");');
  AppendLine(Result, '    controls.className = "index-controls";');
  AppendLine(Result, '    const categories = symbolIndex.querySelector(".symbol-filters");');
  AppendLine(Result, '    categories.before(controls);');
  AppendLine(Result, '    controls.append(label, categories);');
  AppendLine(Result, '    const keys = symbolEntries.map(entry => {');
  AppendLine(Result, '      const unit = entry.querySelector(".symbol-index-unit");');
  AppendLine(Result, '      return ((unit ? unit.textContent + "." : "") + entry.querySelector("a").textContent).toLowerCase();');
  AppendLine(Result, '    });');
  AppendLine(Result, '    narrow.addEventListener("input", updateSymbolIndex);');
  AppendLine(Result, '    narrow.addEventListener("keydown", event => {');
  AppendLine(Result, '      if (event.key !== "Escape") return;');
  AppendLine(Result, '      event.preventDefault();');
  AppendLine(Result, '      narrow.value = "";');
  AppendLine(Result, '      updateSymbolIndex();');
  AppendLine(Result, '    });');
  AppendLine(Result, '    function symbolGroups() {');
  AppendLine(Result, '      return symbolFilters.filter(function (filter) ' +
    '{ return filter.checked; })');
  AppendLine(Result, '        .map(function (filter) { return filter.value; });');
  AppendLine(Result, '    }');
  AppendLine(Result, '    function updateSymbolIndex() {');
  AppendLine(Result, '      var groups = symbolGroups();');
  AppendLine(Result, '      var visible = 0;');
  AppendLine(Result, '      const query = narrow.value.trim().toLowerCase();');
  AppendLine(Result, '      symbolEntries.forEach(function (entry, i) {');
  AppendLine(Result, '        const shown = groups.includes(entry.dataset.symbolKind) && keys[i].includes(query);');
  AppendLine(Result, '        entry.hidden = !shown;');
  AppendLine(Result, '        if (shown) visible += 1;');
  AppendLine(Result, '      });');
  AppendLine(Result, '      symbolSections.forEach(function (section) {');
  AppendLine(Result, '        var any = section.querySelector(' +
    '"[data-symbol-entry]:not([hidden])");');
  AppendLine(Result, '        section.hidden = !any;');
  AppendLine(Result, '        var jump = symbolIndex.querySelector(''.letter-bar a[href="#'' + section.id + ''"]'');');
  AppendLine(Result, '        if (jump) jump.hidden = !any;');
  AppendLine(Result, '      });');
  AppendLine(Result, '      if (symbolStatus) {');
  AppendLine(Result, '        symbolStatus.textContent = !visible ? "No matches. Check the name and categories." : visible + ' +
    '(visible === 1 ? " symbol" : " symbols");');
  AppendLine(Result, '      }');
  AppendLine(Result, '    }');
  AppendLine(Result, '    symbolFilters.forEach(function (filter) {');
  AppendLine(Result, '      filter.addEventListener("change", updateSymbolIndex);');
  AppendLine(Result, '    });');
  AppendLine(Result, '    function applySymbolHash() {');
  AppendLine(Result, '      var hash = window.location.hash.replace(/^#/, "");');
  AppendLine(Result, '      var known = ["types", "routines", "members", ' +
    '"constants", "variables"];');
  AppendLine(Result, '      if (known.indexOf(hash) < 0) return;');
  AppendLine(Result, '      symbolFilters.forEach(function (filter) {');
  AppendLine(Result, '        filter.checked = filter.value === hash;');
  AppendLine(Result, '      });');
  AppendLine(Result, '      updateSymbolIndex();');
  AppendLine(Result, '    }');
  AppendLine(Result, '    applySymbolHash();');
  AppendLine(Result, '    window.addEventListener("hashchange", applySymbolHash);');
  AppendLine(Result, '  }');
  AppendLine(Result, '  var unitSwitcher = document.querySelector(' +
    '"[data-unit-switcher]");');
  AppendLine(Result, '  if (!unitSwitcher) return;');
  AppendLine(Result, '  var unitInput = unitSwitcher.querySelector("[data-unit-switcher-filter]");');
  AppendLine(Result, '  var unitList = unitSwitcher.querySelector("[data-unit-switcher-list]");');
  AppendLine(Result, '  var unitStatus = unitSwitcher.querySelector("[data-unit-switcher-status]");');
  AppendLine(Result, '  var unitSummary = unitSwitcher.querySelector("summary");');
  AppendLine(Result, '  var unitItems = Array.prototype.slice.call(unitList.querySelectorAll("li"));');
  AppendLine(Result, '  function visibleUnitLinks() {');
  AppendLine(Result, '    return unitItems.filter(function (item) { return !item.hidden; })');
  AppendLine(Result, '      .map(function (item) { return item.querySelector("a"); });');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function updateUnitSwitcher() {');
  AppendLine(Result, '    var query = unitInput.value.trim().toLowerCase();');
  AppendLine(Result, '    unitItems.forEach(function (item) {');
  AppendLine(Result, '      var link = item.querySelector("a");');
  AppendLine(Result, '      item.hidden = link.textContent.toLowerCase().indexOf(query) < 0;');
  AppendLine(Result, '    });');
  AppendLine(Result, '    var count = visibleUnitLinks().length;');
  AppendLine(Result, '    unitStatus.textContent = count ? count + (count === 1 ? " unit" : " units") : ' +
    '"No units match “" + unitInput.value.trim() + "”.";');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function moveUnitFocus(current, offset) {');
  AppendLine(Result, '    var links = visibleUnitLinks();');
  AppendLine(Result, '    if (!links.length) return;');
  AppendLine(Result, '    var index = links.indexOf(current);');
  AppendLine(Result, '    links[(index + offset + links.length) % links.length].focus();');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function closeUnitSwitcher() {');
  AppendLine(Result, '    unitSwitcher.open = false;');
  AppendLine(Result, '    unitSummary.focus();');
  AppendLine(Result, '  }');
  AppendLine(Result, '  unitInput.addEventListener("input", updateUnitSwitcher);');
  AppendLine(Result, '  unitInput.addEventListener("keydown", function (event) {');
  AppendLine(Result, '    if (event.key === "ArrowDown") {');
  AppendLine(Result, '      var links = visibleUnitLinks();');
  AppendLine(Result, '      if (links.length) { event.preventDefault(); links[0].focus(); }');
  AppendLine(Result, '    } else if (event.key === "Escape") {');
  AppendLine(Result, '      event.preventDefault(); unitInput.value = ""; updateUnitSwitcher(); closeUnitSwitcher();');
  AppendLine(Result, '    }');
  AppendLine(Result, '  });');
  AppendLine(Result, '  unitList.addEventListener("keydown", function (event) {');
  AppendLine(Result, '    var link = event.target.closest("a");');
  AppendLine(Result, '    if (!link) return;');
  AppendLine(Result, '    if (event.key === "ArrowDown") { event.preventDefault(); moveUnitFocus(link, 1); }');
  AppendLine(Result, '    else if (event.key === "ArrowUp") { event.preventDefault(); moveUnitFocus(link, -1); }');
  AppendLine(Result, '    else if (event.key === "Escape") { event.preventDefault(); closeUnitSwitcher(); }');
  AppendLine(Result, '  });');
  AppendLine(Result, '  unitSwitcher.addEventListener("toggle", function () {');
  AppendLine(Result, '    if (unitSwitcher.open) unitInput.focus();');
  AppendLine(Result, '  });');
  AppendLine(Result, '}());');
end;

function HTMLMathScript: UTF8String;
begin
  Result := '';
  AppendLine(Result, '(function () {');
  AppendLine(Result, '  "use strict";');
  AppendLine(Result, '  function sourceText(element, displayMode) {');
  AppendLine(Result, '    var source = element.textContent.trim();');
  AppendLine(Result, '    var delimiter = displayMode ? "$$" : "$";');
  AppendLine(Result, '    if (source.indexOf(delimiter) === 0 && ' +
    'source.slice(-delimiter.length) === delimiter) {');
  AppendLine(Result, '      source = source.slice(delimiter.length, ' +
    '-delimiter.length);');
  AppendLine(Result, '    }');
  AppendLine(Result, '    return source.trim();');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function renderElement(element) {');
  AppendLine(Result, '    var displayMode = element.hasAttribute("data-math-display");');
  AppendLine(Result, '    var original = element.textContent;');
  AppendLine(Result, '    var source = sourceText(element, displayMode);');
  AppendLine(Result, '    try {');
  AppendLine(Result, '      window.katex.render(source, element, {');
  AppendLine(Result, '        displayMode: displayMode,');
  AppendLine(Result, '        throwOnError: true,');
  AppendLine(Result, '        strict: "warn",');
  AppendLine(Result, '        trust: false');
  AppendLine(Result, '      });');
  AppendLine(Result, '      element.setAttribute("data-math-rendered", "true");');
  AppendLine(Result, '    } catch (error) {');
  AppendLine(Result, '      var message = error && error.message ? error.message : ' +
    '"unknown KaTeX error";');
  AppendLine(Result, '      element.textContent = original;');
  AppendLine(Result, '      element.classList.add("math-error");');
  AppendLine(Result, '      element.setAttribute("data-math-error", "true");');
  AppendLine(Result, '      element.setAttribute("title", "KaTeX: " + message);');
  AppendLine(Result, '      console.warn("PasWeave could not render mathematics:", ' +
    'source, error);');
  AppendLine(Result, '    }');
  AppendLine(Result, '  }');
  AppendLine(Result, '  if (!window.katex || typeof window.katex.render !== "function") {');
  AppendLine(Result, '    document.documentElement.classList.add("math-unavailable");');
  AppendLine(Result, '    console.warn("PasWeave could not load the local KaTeX runtime.");');
  AppendLine(Result, '    return;');
  AppendLine(Result, '  }');
  AppendLine(Result, '  document.querySelectorAll(' +
    '"[data-math-inline], [data-math-display]").forEach(renderElement);');
  AppendLine(Result, '}());');
end;

function HTMLDiagramScript: UTF8String;
begin
  Result := '';
  AppendLine(Result, '(function () {');
  AppendLine(Result, '  "use strict";');
  AppendLine(Result, '  var MIN_SCALE = 0.5;');
  AppendLine(Result, '  var MAX_SCALE = 3;');
  AppendLine(Result, '  var SCALE_STEP = 0.25;');
  AppendLine(Result, '  var PAN_STEP = 96;');
  AppendLine(Result, '  var diagrams = Array.prototype.slice.call(' +
    'document.querySelectorAll("[data-mermaid]"));');
  AppendLine(Result, '  if (!diagrams.length) return;');
  AppendLine(Result, '  var reducedMotion = window.matchMedia && ' +
    'window.matchMedia("(prefers-reduced-motion: reduce)").matches;');
  AppendLine(Result, '  diagrams.forEach(function (diagram) {');
  AppendLine(Result, '    if (diagram.getAttribute("data-mermaid-source") == null) {');
  AppendLine(Result, '      diagram.setAttribute("data-mermaid-source", ' +
    'diagram.textContent);');
  AppendLine(Result, '    }');
  AppendLine(Result, '  });');
  AppendLine(Result, '  function activeScheme() {');
  AppendLine(Result, '    var attr = document.documentElement.getAttribute(' +
    '"data-theme");');
  AppendLine(Result, '    if (attr === "dark") return "dark";');
  AppendLine(Result, '    if (attr === "light") return "light";');
  AppendLine(Result, '    return window.matchMedia && window.matchMedia(' +
    '"(prefers-color-scheme: dark)").matches ? "dark" : "light";');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function interactionElements(diagram) {');
  AppendLine(Result, '    var section = diagram.closest(' +
    '"[data-diagram-section]");');
  AppendLine(Result, '    return {');
  AppendLine(Result, '      section: section,');
  AppendLine(Result, '      toolbar: section && section.querySelector(' +
    '"[data-diagram-toolbar]"),');
  AppendLine(Result, '      help: section && section.querySelector(' +
    '"[data-diagram-help]")');
  AppendLine(Result, '    };');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function hideDiagram(diagram) {');
  AppendLine(Result, '    var container = diagram.closest(' +
    '"[data-diagram-container]");');
  AppendLine(Result, '    var elements = interactionElements(diagram);');
  AppendLine(Result, '    if (container) {');
  AppendLine(Result, '      container.hidden = true;');
  AppendLine(Result, '      container.removeAttribute("data-diagram-rendering");');
  AppendLine(Result, '      container.setAttribute("aria-hidden", "true");');
  AppendLine(Result, '    }');
  AppendLine(Result, '    if (elements.toolbar) elements.toolbar.hidden = true;');
  AppendLine(Result, '    if (elements.help) elements.help.hidden = true;');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function setDisabled(control, disabled) {');
  AppendLine(Result, '    if (control) control.disabled = disabled;');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function setupInteraction(diagram, container, section) {');
  AppendLine(Result, '    var toolbar = section && section.querySelector(' +
    '"[data-diagram-toolbar]");');
  AppendLine(Result, '    var help = section && section.querySelector(' +
    '"[data-diagram-help]");');
  AppendLine(Result, '    if (!container || !toolbar) return;');
  AppendLine(Result, '    var state = container._pasweaveDiagramState;');
  AppendLine(Result, '    if (!state) {');
  AppendLine(Result, '      state = container._pasweaveDiagramState = {');
  AppendLine(Result, '        scale: 1, drag: null, suppressClick: false');
  AppendLine(Result, '      };');
  AppendLine(Result, '      var zoomOut = toolbar.querySelector(' +
    '"[data-diagram-zoom-out]");');
  AppendLine(Result, '      var zoomIn = toolbar.querySelector(' +
    '"[data-diagram-zoom-in]");');
  AppendLine(Result, '      var scaleOutput = toolbar.querySelector(' +
    '"[data-diagram-scale]");');
  AppendLine(Result, '      var panLeft = toolbar.querySelector(' +
    '"[data-diagram-pan-left]");');
  AppendLine(Result, '      var panUp = toolbar.querySelector(' +
    '"[data-diagram-pan-up]");');
  AppendLine(Result, '      var panDown = toolbar.querySelector(' +
    '"[data-diagram-pan-down]");');
  AppendLine(Result, '      var panRight = toolbar.querySelector(' +
    '"[data-diagram-pan-right]");');
  AppendLine(Result, '      var reset = toolbar.querySelector(' +
    '"[data-diagram-reset]");');
  AppendLine(Result, '      var panControls = [panLeft, panUp, panDown, panRight];');
  AppendLine(Result, '      function currentSvg() {');
  AppendLine(Result, '        return diagram.querySelector("svg");');
  AppendLine(Result, '      }');
  AppendLine(Result, '      function updateControls() {');
  AppendLine(Result, '        var maxLeft = Math.max(0, container.scrollWidth - ' +
    'container.clientWidth);');
  AppendLine(Result, '        var maxTop = Math.max(0, container.scrollHeight - ' +
    'container.clientHeight);');
  AppendLine(Result, '        var left = Math.max(0, Math.min(maxLeft, ' +
    'container.scrollLeft));');
  AppendLine(Result, '        var top = Math.max(0, Math.min(maxTop, ' +
    'container.scrollTop));');
  AppendLine(Result, '        if (scaleOutput) scaleOutput.textContent = ' +
    'Math.round(state.scale * 100) + "%";');
  AppendLine(Result, '        container.setAttribute("data-diagram-scale", ' +
    'String(Math.round(state.scale * 100)));');
  AppendLine(Result, '        container.setAttribute("data-diagram-pan-x", ' +
    'String(Math.round(left)));');
  AppendLine(Result, '        container.setAttribute("data-diagram-pan-y", ' +
    'String(Math.round(top)));');
  AppendLine(Result, '        setDisabled(zoomOut, state.scale <= MIN_SCALE);');
  AppendLine(Result, '        setDisabled(zoomIn, state.scale >= MAX_SCALE);');
  AppendLine(Result, '        setDisabled(panLeft, left <= 1);');
  AppendLine(Result, '        setDisabled(panUp, top <= 1);');
  AppendLine(Result, '        setDisabled(panRight, left >= maxLeft - 1);');
  AppendLine(Result, '        setDisabled(panDown, top >= maxTop - 1);');
  AppendLine(Result, '        setDisabled(reset, state.scale === 1 && ' +
    'left <= 1 && top <= 1);');
  AppendLine(Result, '      }');
  AppendLine(Result, '      function applyScale(nextScale) {');
  AppendLine(Result, '        var svg = currentSvg();');
  AppendLine(Result, '        if (!svg) return;');
  AppendLine(Result, '        nextScale = Math.max(MIN_SCALE, ' +
    'Math.min(MAX_SCALE, Math.round(nextScale * 100) / 100));');
  AppendLine(Result, '        if (nextScale === state.scale) return;');
  AppendLine(Result, '        var oldWidth = Math.max(1, ' +
    'container.scrollWidth);');
  AppendLine(Result, '        var oldHeight = Math.max(1, ' +
    'container.scrollHeight);');
  AppendLine(Result, '        var centerX = (container.scrollLeft + ' +
    'container.clientWidth / 2) / oldWidth;');
  AppendLine(Result, '        var centerY = (container.scrollTop + ' +
    'container.clientHeight / 2) / oldHeight;');
  AppendLine(Result, '        state.scale = nextScale;');
  AppendLine(Result, '        svg.style.maxWidth = "none";');
  AppendLine(Result, '        svg.style.width = Math.round(state.scale * 100) + ' +
    '"%";');
  AppendLine(Result, '        container.scrollLeft = Math.max(0, centerX * ' +
    'container.scrollWidth - container.clientWidth / 2);');
  AppendLine(Result, '        container.scrollTop = Math.max(0, centerY * ' +
    'container.scrollHeight - container.clientHeight / 2);');
  AppendLine(Result, '        updateControls();');
  AppendLine(Result, '      }');
  AppendLine(Result, '      function pan(left, top) {');
  AppendLine(Result, '        container.scrollBy({');
  AppendLine(Result, '          left: left, top: top,');
  AppendLine(Result, '          behavior: reducedMotion ? "auto" : "smooth"');
  AppendLine(Result, '        });');
  AppendLine(Result, '      }');
  AppendLine(Result, '      function resetView() {');
  AppendLine(Result, '        var svg = currentSvg();');
  AppendLine(Result, '        state.scale = 1;');
  AppendLine(Result, '        if (svg) {');
  AppendLine(Result, '          svg.style.maxWidth = "none";');
  AppendLine(Result, '          svg.style.width = "100%";');
  AppendLine(Result, '        }');
  AppendLine(Result, '        container.scrollLeft = 0;');
  AppendLine(Result, '        container.scrollTop = 0;');
  AppendLine(Result, '        updateControls();');
  AppendLine(Result, '      }');
  AppendLine(Result, '      if (zoomOut) zoomOut.addEventListener("click", ' +
    'function () { applyScale(state.scale - SCALE_STEP); });');
  AppendLine(Result, '      if (zoomIn) zoomIn.addEventListener("click", ' +
    'function () { applyScale(state.scale + SCALE_STEP); });');
  AppendLine(Result, '      if (panLeft) panLeft.addEventListener("click", ' +
    'function () { pan(-PAN_STEP, 0); });');
  AppendLine(Result, '      if (panUp) panUp.addEventListener("click", ' +
    'function () { pan(0, -PAN_STEP); });');
  AppendLine(Result, '      if (panDown) panDown.addEventListener("click", ' +
    'function () { pan(0, PAN_STEP); });');
  AppendLine(Result, '      if (panRight) panRight.addEventListener("click", ' +
    'function () { pan(PAN_STEP, 0); });');
  AppendLine(Result, '      if (reset) reset.addEventListener("click", ' +
    'resetView);');
  AppendLine(Result, '      container.addEventListener("keydown", ' +
    'function (event) {');
  AppendLine(Result, '        if (event.target !== container) return;');
  AppendLine(Result, '        if (event.altKey || event.ctrlKey || ' +
    'event.metaKey) return;');
  AppendLine(Result, '        var handled = true;');
  AppendLine(Result, '        if (event.key === "ArrowLeft") pan(-PAN_STEP, 0);');
  AppendLine(Result, '        else if (event.key === "ArrowRight") ' +
    'pan(PAN_STEP, 0);');
  AppendLine(Result, '        else if (event.key === "ArrowUp") pan(0, -PAN_STEP);');
  AppendLine(Result, '        else if (event.key === "ArrowDown") pan(0, PAN_STEP);');
  AppendLine(Result, '        else if (event.key === "+" || event.key === "=") ' +
    'applyScale(state.scale + SCALE_STEP);');
  AppendLine(Result, '        else if (event.key === "-" || event.key === "_") ' +
    'applyScale(state.scale - SCALE_STEP);');
  AppendLine(Result, '        else if (event.key === "0") resetView();');
  AppendLine(Result, '        else handled = false;');
  AppendLine(Result, '        if (handled) event.preventDefault();');
  AppendLine(Result, '      });');
  AppendLine(Result, '      container.addEventListener("scroll", updateControls, ' +
    '{ passive: true });');
  AppendLine(Result, '      container.addEventListener("pointerdown", ' +
    'function (event) {');
  AppendLine(Result, '        if (event.button !== 0 || ' +
    'event.pointerType === "touch" || event.target.closest("a, button")) ' +
    'return;');
  AppendLine(Result, '        state.drag = { id: event.pointerId, ' +
    'x: event.clientX, y: event.clientY, left: container.scrollLeft, ' +
    'top: container.scrollTop };');
  AppendLine(Result, '        state.suppressClick = false;');
  AppendLine(Result, '        container.setPointerCapture(event.pointerId);');
  AppendLine(Result, '        container.setAttribute("data-diagram-dragging", "");');
  AppendLine(Result, '        event.preventDefault();');
  AppendLine(Result, '      });');
  AppendLine(Result, '      container.addEventListener("pointermove", ' +
    'function (event) {');
  AppendLine(Result, '        if (!state.drag || state.drag.id !== ' +
    'event.pointerId) return;');
  AppendLine(Result, '        var deltaX = event.clientX - state.drag.x;');
  AppendLine(Result, '        var deltaY = event.clientY - state.drag.y;');
  AppendLine(Result, '        if (Math.abs(deltaX) > 3 || Math.abs(deltaY) > 3) ' +
    'state.suppressClick = true;');
  AppendLine(Result, '        container.scrollLeft = state.drag.left - deltaX;');
  AppendLine(Result, '        container.scrollTop = state.drag.top - deltaY;');
  AppendLine(Result, '        event.preventDefault();');
  AppendLine(Result, '      });');
  AppendLine(Result, '      function endDrag(event) {');
  AppendLine(Result, '        if (!state.drag || state.drag.id !== ' +
    'event.pointerId) return;');
  AppendLine(Result, '        state.drag = null;');
  AppendLine(Result, '        container.removeAttribute("data-diagram-dragging");');
  AppendLine(Result, '        if (container.hasPointerCapture(event.pointerId)) ' +
    'container.releasePointerCapture(event.pointerId);');
  AppendLine(Result, '        window.setTimeout(function () { ' +
    'state.suppressClick = false; }, 0);');
  AppendLine(Result, '      }');
  AppendLine(Result, '      container.addEventListener("pointerup", endDrag);');
  AppendLine(Result, '      container.addEventListener("pointercancel", endDrag);');
  AppendLine(Result, '      container.addEventListener("click", ' +
    'function (event) {');
  AppendLine(Result, '        if (!state.suppressClick) return;');
  AppendLine(Result, '        event.preventDefault();');
  AppendLine(Result, '        event.stopPropagation();');
  AppendLine(Result, '      }, true);');
  AppendLine(Result, '      if (window.ResizeObserver) ' +
    'new window.ResizeObserver(updateControls).observe(container);');
  AppendLine(Result, '      state.updateControls = updateControls;');
  AppendLine(Result, '      state.panControls = panControls;');
  AppendLine(Result, '    }');
  AppendLine(Result, '    var svg = diagram.querySelector("svg");');
  AppendLine(Result, '    state.scale = 1;');
  AppendLine(Result, '    state.drag = null;');
  AppendLine(Result, '    state.suppressClick = false;');
  AppendLine(Result, '    if (svg) {');
  AppendLine(Result, '      svg.style.maxWidth = "none";');
  AppendLine(Result, '      svg.style.width = "100%";');
  AppendLine(Result, '    }');
  AppendLine(Result, '    container.scrollLeft = 0;');
  AppendLine(Result, '    container.scrollTop = 0;');
  AppendLine(Result, '    container.setAttribute("data-diagram-interactive", "");');
  AppendLine(Result, '    container.setAttribute("aria-keyshortcuts", ' +
    '"ArrowLeft ArrowRight ArrowUp ArrowDown + - 0");');
  AppendLine(Result, '    if (state.panControls) state.panControls.forEach(' +
    'function (control) {');
  AppendLine(Result, '      if (control) control.removeAttribute("aria-hidden");');
  AppendLine(Result, '    });');
  AppendLine(Result, '    toolbar.hidden = false;');
  AppendLine(Result, '    if (help) help.hidden = false;');
  AppendLine(Result, '    if (state.updateControls) state.updateControls();');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function unavailable(error) {');
  AppendLine(Result, '    document.documentElement.classList.add(' +
    '"diagram-unavailable");');
  AppendLine(Result, '    diagrams.forEach(hideDiagram);');
  AppendLine(Result, '    console.warn("PasWeave could not render the architecture ' +
    'diagrams.", error || "local Mermaid runtime unavailable");');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function prepareDiagrams() {');
  AppendLine(Result, '    diagrams.forEach(function (diagram) {');
  AppendLine(Result, '      var container = diagram.closest(' +
    '"[data-diagram-container]");');
  AppendLine(Result, '      var source = diagram.getAttribute(' +
    '"data-mermaid-source");');
  AppendLine(Result, '      if (source != null) diagram.textContent = source;');
  AppendLine(Result, '      diagram.removeAttribute("data-diagram-rendered");');
  AppendLine(Result, '      if (container) {');
  AppendLine(Result, '        container.hidden = false;');
  AppendLine(Result, '        container.setAttribute("data-diagram-rendering", "");');
  AppendLine(Result, '        container.setAttribute("aria-hidden", "true");');
  AppendLine(Result, '        container.removeAttribute("data-diagram-interactive");');
  AppendLine(Result, '      }');
  AppendLine(Result, '    });');
  AppendLine(Result, '  }');
  AppendLine(Result, '  function renderDiagrams() {');
  AppendLine(Result, '    prepareDiagrams();');
  AppendLine(Result, '    var theme = activeScheme();');
  AppendLine(Result, '    try {');
  AppendLine(Result, '      window.mermaid.initialize({');
  AppendLine(Result, '        startOnLoad: false,');
  AppendLine(Result, '        securityLevel: "loose",');
  AppendLine(Result, '        deterministicIds: true,');
  AppendLine(Result, '        deterministicIDSeed: ' +
    '"pasweave-architecture-diagrams",');
  AppendLine(Result, '        theme: theme === "dark" ? "dark" : "neutral",');
  AppendLine(Result, '        flowchart: { htmlLabels: false, ' +
    'useMaxWidth: true }');
  AppendLine(Result, '      });');
  AppendLine(Result, '      Promise.resolve(window.mermaid.run({');
  AppendLine(Result, '        nodes: diagrams, suppressErrors: true');
  AppendLine(Result, '      })).then(function () {');
  AppendLine(Result, '        diagrams.forEach(function (diagram) {');
  AppendLine(Result, '          var section = diagram.closest(' +
    '"[data-diagram-section]");');
  AppendLine(Result, '          var container = diagram.closest(' +
    '"[data-diagram-container]");');
  AppendLine(Result, '          var fallback = section && section.querySelector(' +
    '"[data-diagram-fallback]");');
  AppendLine(Result, '          if (!diagram.querySelector("svg")) {');
  AppendLine(Result, '            hideDiagram(diagram);');
  AppendLine(Result, '            return;');
  AppendLine(Result, '          }');
  AppendLine(Result, '          diagram.setAttribute("data-diagram-rendered", ' +
    '"true");');
  AppendLine(Result, '          if (container) {');
  AppendLine(Result, '            container.removeAttribute(' +
    '"data-diagram-rendering");');
  AppendLine(Result, '            container.removeAttribute("aria-hidden");');
  AppendLine(Result, '          }');
  AppendLine(Result, '          setupInteraction(diagram, container, section);');
  AppendLine(Result, '          if (fallback) fallback.removeAttribute("open");');
  AppendLine(Result, '        });');
  AppendLine(Result, '      }).catch(unavailable);');
  AppendLine(Result, '    } catch (error) {');
  AppendLine(Result, '      unavailable(error);');
  AppendLine(Result, '    }');
  AppendLine(Result, '  }');
  AppendLine(Result, '  if (!window.mermaid || ' +
    'typeof window.mermaid.run !== "function") {');
  AppendLine(Result, '    unavailable();');
  AppendLine(Result, '    return;');
  AppendLine(Result, '  }');
  AppendLine(Result, '  renderDiagrams();');
  AppendLine(Result, '  document.addEventListener("pasweave:themechange", ' +
    'function () { renderDiagrams(); });');
  AppendLine(Result, '}());');
end;

end.
