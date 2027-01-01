unit PasWeave.Render.HTML.CSS;

{$mode objfpc}{$H+}{$J+}
{$codepage utf8}

interface

uses
  PasWeave.Model;

function HTMLStylesheet(AProject: TDocProject): UTF8String;

implementation

uses
  Classes, SysUtils, PasWeave.Render.Support;

function HTMLStylesheet(AProject: TDocProject): UTF8String;
var
  Accent: string;
  AccentAlt: string;
  FontFamily: string;
  AccentDark: string;
  AccentAltDark: string;
begin
  Result := '';
  { The CLI validates these tokens, but the model is public API: fall back to
    the documented defaults so a programmatic caller cannot inject CSS. }
  if IsValidThemeColor(AProject.ThemeAccent) then
    Accent := AProject.ThemeAccent
  else
    Accent := DefaultThemeAccent;
  if IsValidThemeColor(AProject.ThemeAccentAlt) then
    AccentAlt := AProject.ThemeAccentAlt
  else
    AccentAlt := DefaultThemeAccentAlt;
  if IsValidThemeFont(AProject.ThemeFont) then
    FontFamily := AProject.ThemeFont
  else
    FontFamily := DefaultThemeFont;
  if Accent = DefaultThemeAccent then
    AccentDark := '#a99eff'
  else
    AccentDark := LightenThemeColor(Accent, 40);
  if AccentAlt = DefaultThemeAccentAlt then
    AccentAltDark := '#63d7ca'
  else
    AccentAltDark := LightenThemeColor(AccentAlt, 40);
  AppendLine(Result, ':root, :root[data-theme="system"] {');
  AppendLine(Result, '  color-scheme: light;');
  AppendLine(Result, '  --scheme: light;');
  AppendLine(Result, '  --bg: #f7f8fc; --surface: #ffffff; --surface-2: #eef1f8;');
  AppendLine(Result, '  --text: #172033; --muted: #526077; --line: #dbe1ec;');
  AppendLine(Result, '  --accent: ' + Accent + '; --accent-2: ' +
    AccentAlt + '; --code: #182034;');
  AppendLine(Result, '  --font-family: "' + FontFamily + '";');
  AppendLine(Result, '  --warning-bg: #fff8e6; --warning-line: #e5a923; ' +
    '--warning-text: #5e460e;');
  AppendLine(Result, '  --danger-bg: #fff0f3; --danger-line: #d13f61; ' +
    '--danger-text: #751b31;');
  AppendLine(Result, '  --error-text: #b42318;');
  AppendLine(Result, '  --shadow: 0 18px 48px rgba(31, 42, 68, .09);');
  AppendLine(Result, '}');
  AppendLine(Result, ':root[data-theme="dark"] {');
  AppendLine(Result, '  color-scheme: dark;');
  AppendLine(Result, '  --scheme: dark;');
  AppendLine(Result, '  --bg: #10131c; --surface: #171c28; --surface-2: #202637;');
  AppendLine(Result, '  --text: #e8ebf4; --muted: #9ba5ba; --line: #30384c;');
  AppendLine(Result, '  --accent: ' + AccentDark + '; --accent-2: ' +
    AccentAltDark + '; --code: #0b0e15;');
  AppendLine(Result, '  --warning-bg: #332a13; --warning-line: #e5b94f; ' +
    '--warning-text: #ffe5a6;');
  AppendLine(Result, '  --danger-bg: #361922; --danger-line: #d13f61; ' +
    '--danger-text: #ffb7c6;');
  AppendLine(Result, '  --error-text: #fda29b;');
  AppendLine(Result, '  --shadow: 0 18px 48px rgba(0,0,0,.28);');
  AppendLine(Result, '}');
  AppendLine(Result, '@media (prefers-color-scheme: dark) {');
  AppendLine(Result, '  :root:not([data-theme="light"]) {');
  AppendLine(Result, '    color-scheme: dark;');
  AppendLine(Result, '    --scheme: dark;');
  AppendLine(Result, '    --bg: #10131c; --surface: #171c28; ' +
    '--surface-2: #202637;');
  AppendLine(Result, '    --text: #e8ebf4; --muted: #9ba5ba; ' +
    '--line: #30384c;');
  AppendLine(Result, '    --accent: ' + AccentDark + '; --accent-2: ' +
    AccentAltDark + '; --code: #0b0e15;');
  AppendLine(Result, '    --warning-bg: #332a13; --warning-line: #e5b94f; ' +
    '--warning-text: #ffe5a6;');
  AppendLine(Result, '    --danger-bg: #361922; --danger-line: #d13f61; ' +
    '--danger-text: #ffb7c6;');
  AppendLine(Result, '    --error-text: #fda29b;');
  AppendLine(Result, '    --shadow: 0 18px 48px rgba(0,0,0,.28);');
  AppendLine(Result, '  }');
  AppendLine(Result, '}');
  AppendLine(Result, '* { box-sizing: border-box; }');
  AppendLine(Result, 'html { scroll-padding-top: 94px; }');
  AppendLine(Result, 'body { margin: 0; background: var(--bg); color: var(--text); ' +
    'font: 16px/1.65 var(--font-family, "Inter"), ui-sans-serif, system-ui, ' +
    '-apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }');
  AppendLine(Result, 'a { color: var(--link); text-decoration-thickness: .08em; ' +
    'text-underline-offset: .18em; }');
  AppendLine(Result, ':root { --link: color-mix(in srgb, var(--accent) 78%, var(--text)); }');
  AppendLine(Result, ':root { --accent-ink: color-mix(in srgb, var(--accent-2) 60%, var(--text)); }');
  AppendLine(Result, 'a:hover { color: var(--accent-ink); }');
  AppendLine(Result, ':where(a, button, input, select, summary):focus-visible { ' +
    'outline: 3px solid color-mix(in srgb, var(--accent) 45%, transparent); ' +
    'outline-offset: 2px; }');
  AppendLine(Result, 'code { font-family: "Cascadia Code", "SFMono-Regular", ' +
    'Consolas, monospace; font-size: .9em; }');
  AppendLine(Result, '.shell { width: min(1180px, calc(100% - 40px)); margin: 0 auto; }');
  AppendLine(Result, '.skip-link { position: fixed; left: 16px; top: -80px; ' +
    'z-index: 100; padding: 10px 14px; background: var(--text); color: ' +
    'var(--surface); border-radius: 8px; }');
  AppendLine(Result, ':is(input, select, button, summary, [tabindex="0"]):focus-visible { outline: 3px solid var(--link); outline-offset: 2px; }');
  AppendLine(Result, '@media (forced-colors: active) { :focus-visible { outline: 3px solid Highlight !important; } }');
  AppendLine(Result, '.skip-link:focus { top: 12px; }');
  AppendLine(Result, '.skip-link:hover { color: var(--surface); text-decoration-thickness: .15em; }');
  AppendLine(Result, '.site-header { position: sticky; top: 0; z-index: 20; ' +
    'background: color-mix(in srgb, var(--surface) 90%, transparent); ' +
    'backdrop-filter: blur(16px); border-bottom: 1px solid var(--line); }');
  AppendLine(Result, '.header-inner { min-height: 72px; display: flex; ' +
    'align-items: center; justify-content: space-between; gap: 28px; }');
  AppendLine(Result, '.brand { display: inline-flex; align-items: center; gap: 12px; min-width: 0; ' +
    'color: var(--text); text-decoration: none; line-height: 1.15; }');
  AppendLine(Result, '.brand-mark { flex: none; width: 38px; height: 38px; display: grid; ' +
    'place-items: center; border-radius: 11px; color: var(--surface); font-weight: 800; ' +
    'font-size: .78rem; letter-spacing: .04em; background: linear-gradient(' +
    '135deg, var(--accent), var(--accent-ink)); box-shadow: var(--shadow); }');
  AppendLine(Result, '.brand > span:last-child { overflow: hidden; white-space: nowrap; text-overflow: ellipsis; }');
  AppendLine(Result, '.site-search input::placeholder { color: var(--muted); opacity: 1; }');
  AppendLine(Result, '.search-panel summary { padding: 10px 8px; font-weight: 650; cursor: pointer; }');
  AppendLine(Result, '.search-panel summary span { color: var(--muted); font-weight: 400; }');
  AppendLine(Result, '.brand small { display: block; margin-top: 3px; color: ' +
    'var(--muted); font-size: .72rem; font-weight: 600; letter-spacing: .06em; ' +
    'text-transform: uppercase; }');
  AppendLine(Result, '.site-search { position: relative; width: min(440px, 48vw); }');
  AppendLine(Result, '.site-search input { width: 100%; height: 42px; padding: ' +
    '0 15px; border: 1px solid var(--line); border-radius: 12px; background: ' +
    'var(--surface-2); color: var(--text); font: inherit; outline: none; }');
  AppendLine(Result, '.site-search input:focus { border-color: var(--accent); ' +
    'box-shadow: 0 0 0 4px color-mix(in srgb, var(--accent) 16%, transparent); }');
  AppendLine(Result, '.search-panel { position: absolute; top: 50px; right: 0; ' +
    'width: min(620px, 88vw); max-height: min(65vh, 560px); overflow: auto; ' +
    'padding: 10px; border: 1px solid var(--line); border-radius: 14px; ' +
    'background: var(--surface); box-shadow: var(--shadow); }');
  AppendLine(Result, '.search-panel[hidden] { display: none; }');
  AppendLine(Result, '.signature-users { margin-block: .75rem; font-size: .9rem; overflow-wrap: anywhere; }');
  AppendLine(Result, '.signature-users summary { cursor: pointer; font-weight: 600; padding-block: .75rem; }');
  AppendLine(Result, '.signature-users ul { list-style: none; margin: 0; padding: 0; }');
  AppendLine(Result, '.signature-users a { display: block; padding-block: .75rem; font-family: Consolas, monospace; }');
  AppendLine(Result, '.search-status { margin: 4px 8px 8px; color: var(--muted); ' +
    'font-size: .84rem; }');
  AppendLine(Result, '.search-filters { display: grid; grid-template-columns: ' +
    'repeat(2, minmax(0, 1fr)); gap: 10px; margin: 0 0 10px; padding: 4px 8px 12px; ' +
    'min-width: 0; border: 0; border-bottom: 1px solid var(--line); }');
  AppendLine(Result, '.search-filters label { display: grid; gap: 4px; color: ' +
    'var(--muted); font-size: .72rem; font-weight: 750; letter-spacing: .04em; ' +
    'text-transform: uppercase; }');
  AppendLine(Result, '.search-filters select { min-width: 0; height: 34px; padding: ' +
    '0 8px; border: 1px solid var(--line); border-radius: 8px; background: ' +
    'var(--surface); color: var(--text); font: inherit; font-weight: 500; ' +
    'letter-spacing: normal; text-transform: none; }');
  AppendLine(Result, '.search-panel ul { list-style: none; margin: 0; padding: 0; }');
  AppendLine(Result, '.search-panel li + li { border-top: 1px solid var(--line); }');
  AppendLine(Result, '.search-result { display: grid; grid-template-columns: 1fr auto; ' +
    'gap: 4px 12px; padding: 10px; color: var(--text); text-decoration: none; ' +
    'border-radius: 9px; }');
  AppendLine(Result, '.search-result mark { background: var(--warning-bg); color: var(--warning-text); font-weight: 700; }');
  AppendLine(Result, '.note-heading, .page-navigator li { overflow-wrap: anywhere; }');
  AppendLine(Result, '.note-heading:target { color: var(--link); }');
  AppendLine(Result, '.note-heading:focus-visible, #unit-sections:focus-visible { outline: 2px solid var(--link); outline-offset: 3px; }');
  AppendLine(Result, '.permalink { display: inline-flex; align-items: center; justify-content: center; width: 44px; height: 44px; vertical-align: middle; color: var(--muted); }');
  AppendLine(Result, '.permalink:hover, .permalink:focus-visible { background: var(--surface-2); color: var(--accent); }');
  AppendLine(Result, '.lesson-links { display: flex; flex-wrap: wrap; gap: 0 1rem; }');
  AppendLine(Result, '.lesson-links a { display: inline-flex; align-items: center; min-height: 44px; }');
  AppendLine(Result, '.search-result:hover, .search-result:focus-visible { background: var(--surface-2); }');
  AppendLine(Result, '.search-result:focus-visible { outline: 2px solid var(--link); outline-offset: -2px; }');
  AppendLine(Result, '.search-result bdi { color: var(--muted); font-weight: 500; }');
  AppendLine(Result, '@media (max-width: 600px) { .search-result bdi { display: block; font-size: .875rem; line-height: 1.4; } }');
  AppendLine(Result, '.search-result strong { min-width: 0; overflow-wrap: anywhere; }');
  AppendLine(Result, '.search-reset { margin: 0 8px 8px; padding: 8px 12px; color: var(--link); background: var(--surface); border: 1px solid var(--line); border-radius: 6px; cursor: pointer; }');
  AppendLine(Result, '.search-more { margin: 6px 0; width: 100%; min-height: 44px; border: 1px solid var(--line); border-radius: 8px; color: var(--link); background: var(--surface); font: inherit; font-weight: 600; cursor: pointer; }');
  AppendLine(Result, '.search-more:hover, .search-reset:hover { background: var(--surface-2); }');
  AppendLine(Result, '.symbol:target h3 { color: var(--link); }');
  AppendLine(Result, '.symbol .declaration { white-space: pre-wrap; overflow-wrap: anywhere; }');
  AppendLine(Result, '.search-result strong code { display: block; margin-top: 4px; white-space: normal; font-size: .875rem; font-weight: 500; line-height: 1.45; }');
  AppendLine(Result, '.search-result small, .search-result span { color: var(--muted); }');
  AppendLine(Result, '.search-result span { font-size: .75rem; text-transform: uppercase; ' +
    'letter-spacing: .06em; }');
  AppendLine(Result, '.search-result small { grid-column: 1 / -1; overflow-wrap: anywhere; }');
  AppendLine(Result, '.main-content { padding: 34px 0 80px; }');
  AppendLine(Result, '.eyebrow { margin: 0 0 8px; color: var(--accent-ink); ' +
    'font-size: .77rem; font-weight: 800; letter-spacing: .13em; ' +
    'text-transform: uppercase; }');
  AppendLine(Result, 'h1, h2, h3, h4 { line-height: 1.2; letter-spacing: -.025em; }');
  AppendLine(Result, '.project-intro h1 { margin: 0; font-size: clamp(2rem, 4vw, 3.25rem); text-wrap: balance; }');
  AppendLine(Result, '.project-intro p:not(.notice) { text-wrap: pretty; }');
  AppendLine(Result, '.project-intro p:not(.notice) { margin: 10px 0 0; color: var(--muted); }');
  AppendLine(Result, '.unit-list { list-style: none; padding: 0; margin: 0; border-top: 1px solid var(--line); }');
  AppendLine(Result, '.unit-list li:not([hidden]) { display: flex; align-items: baseline; justify-content: space-between; gap: 1rem; }');
  AppendLine(Result, '.unit-list li { padding: 16px 0; border-bottom: 1px solid var(--line); overflow-wrap: anywhere; }');
  AppendLine(Result, '.unit-list small { flex: none; font-variant-numeric: tabular-nums; color: var(--muted); }');
  AppendLine(Result, '.unit-list p { max-width: 72ch; margin: 2px 0 0; }');
  AppendLine(Result, '.unit-link { display: inline-flex; align-items: center; min-height: 44px; font-size: 1.2rem; font-weight: 700; }');
  AppendLine(Result, '.unit-directory select, [data-unit-filter] input { font: inherit; color: var(--text); background: var(--surface); max-width: 100%; }');
  AppendLine(Result, '.unit-directory select, [data-unit-filter] input { padding: 8px; min-height: 44px; border: 1px solid var(--muted); border-radius: 6px; }');
  AppendLine(Result, '.diagnostics summary { cursor: pointer; min-height: 44px; }');
  AppendLine(Result, '.code-sample { margin: 18px 0; border-radius: 12px; background: var(--code); color: #eef2ff; }');
  AppendLine(Result, '.code-sample pre { margin: 0; padding-top: 4px; }');
  AppendLine(Result, '.code-tools { display: flex; align-items: center; justify-content: space-between; padding: 0 10px 0 18px; font-size: .85rem; }');
  AppendLine(Result, '.code-tools button { background: none; color: inherit; font: inherit; cursor: pointer; padding: 0 10px; min-height: 44px; border: none; }');
  AppendLine(Result, '.code-tools button:hover { text-decoration: underline; }');
  AppendLine(Result, '.index-section { margin-top: 44px; }');
  AppendLine(Result, '.guide-list { list-style: none; padding: 0; display: grid; column-gap: 2rem; ' +
    'grid-template-columns: repeat(auto-fit, minmax(min(100%, 20rem), 1fr)); }');
  AppendLine(Result, '.guide-list li { border-top: 1px solid var(--line); }');
  AppendLine(Result, '.guide-list a { display: block; padding-block: 1rem; font-weight: 600; overflow-wrap: anywhere; }');
  AppendLine(Result, '.guide-list small { display: block; color: var(--muted); margin-top: .25rem; font-weight: 400; }');
  AppendLine(Result, '.unit-directory .section-heading { flex-wrap: wrap; }');
  AppendLine(Result, '.unit-directory [hidden] { display:none; }');
  AppendLine(Result, '.section-heading, .group-heading { display: flex; align-items: ' +
    'end; justify-content: space-between; gap: 20px; margin-bottom: 18px; }');
  AppendLine(Result, '.section-heading h2, .group-heading h2 { margin: 0; font-size: 1.8rem; }');
  AppendLine(Result, '.section-heading > p { margin: 0; color: var(--muted); }');
  AppendLine(Result, '.group-heading span { min-width: 32px; padding: 3px 9px; ' +
    'border-radius: 999px; background: var(--surface-2); color: var(--muted); ' +
    'font-size: .8rem; text-align: center; }');
  AppendLine(Result, '.table-shell { overflow-x: auto; border: 1px solid var(--line); ' +
    'border-radius: 16px; background: var(--surface); }');
  AppendLine(Result, 'table { width: 100%; border-collapse: collapse; }');
  AppendLine(Result, 'th, td { padding: 13px 16px; border-bottom: 1px solid var(--line); ' +
    'text-align: left; vertical-align: top; }');
  AppendLine(Result, 'tr:last-child td { border-bottom: 0; }');
  AppendLine(Result, 'th { color: var(--muted); font-size: .76rem; letter-spacing: .05em; ' +
    'text-transform: uppercase; }');
  AppendLine(Result, '.number { text-align: right; font-variant-numeric: tabular-nums; }');
  AppendLine(Result, '.diagnostics li { margin: 9px 0; }');
  AppendLine(Result, '.breadcrumb { display: flex; gap: 9px; color: var(--muted); ' +
    'font-size: .86rem; }');
  AppendLine(Result, '.unit-navigation { position: relative; display: grid; ' +
    'grid-template-columns: minmax(240px, 360px) minmax(0, 1fr); ' +
    'align-items: start; gap: 18px; margin: 24px 0 0; }');
  AppendLine(Result, '.unit-switcher { position: relative; min-width: 0; }');
  AppendLine(Result, '.unit-switcher summary { display: flex; align-items: center; ' +
    'justify-content: flex-start; gap: 9px; padding: 10px 13px; ' +
    'border: 1px solid var(--line); border-radius: 11px; background: ' +
    'var(--surface); color: var(--muted); font-size: .84rem; font-weight: 700; ' +
    'cursor: pointer; }');
  AppendLine(Result, '.unit-switcher summary::before { content: "\25B8"; ' +
    'flex: 0 0 auto; color: var(--accent); }');
  AppendLine(Result, '.unit-switcher[open] summary::before { ' +
    'transform: rotate(90deg); }');
  AppendLine(Result, '.unit-switcher-current { min-width: 0; color: var(--text); ' +
    'margin-left: auto; font-weight: 600; overflow-wrap: anywhere; ' +
    'text-align: right; }');
  AppendLine(Result, '.unit-switcher-panel { position: absolute; z-index: 10; ' +
    'top: calc(100% + 8px); left: 0; width: 100%; min-width: min(320px, 90vw); ' +
    'padding: 13px; border: 1px solid var(--line); border-radius: 13px; ' +
    'background: var(--surface); box-shadow: var(--shadow); }');
  AppendLine(Result, '.unit-switcher-panel label { display: block; margin-bottom: ' +
    '5px; color: var(--muted); font-size: .72rem; font-weight: 750; ' +
    'letter-spacing: .04em; text-transform: uppercase; }');
  AppendLine(Result, '.unit-switcher-panel input { width: 100%; height: 38px; ' +
    'padding: 0 10px; border: 1px solid var(--line); border-radius: 9px; ' +
    'background: var(--surface-2); color: var(--text); font: inherit; }');
  AppendLine(Result, '.unit-switcher-status { margin: 8px 2px; color: ' +
    'var(--muted); font-size: .78rem; }');
  AppendLine(Result, '.unit-switcher-list { max-height: min(44vh, 340px); ' +
    'overflow-y: auto; overscroll-behavior: contain; list-style: none; ' +
    'margin: 0; padding: 0; }');
  AppendLine(Result, '.unit-switcher-list li[hidden] { display: none; }');
  AppendLine(Result, '.unit-switcher-list a { display: block; padding: 8px 9px; ' +
    'border-radius: 8px; color: var(--text); text-decoration: none; ' +
    'overflow-wrap: anywhere; }');
  AppendLine(Result, '.unit-switcher-list a:hover { background: var(--surface-2); }');
  AppendLine(Result, '.unit-switcher-list a[aria-current="page"] { background: ' +
    'color-mix(in srgb, var(--accent) 12%, transparent); color: var(--accent); ' +
    'font-weight: 750; }');
  AppendLine(Result, '.page-navigator { display: flex; align-items: baseline; ' +
    'gap: 12px; min-width: 0; padding: 8px 0; }');
  AppendLine(Result, '.page-navigator > span { flex: 0 0 auto; color: var(--muted); ' +
    'font-size: .76rem; font-weight: 800; letter-spacing: .05em; ' +
    'text-transform: uppercase; }');
  AppendLine(Result, '.page-navigator ul { display: flex; flex-wrap: wrap; gap: ' +
    '6px 14px; list-style: none; margin: 0; padding: 0; }');
  AppendLine(Result, '.page-navigator a { font-size: .925rem; font-weight: 700; }');
  AppendLine(Result, '.unit-heading { margin: 34px 0 28px; }');
  AppendLine(Result, '.unit-heading h1 { margin: 0; font-size: clamp(1.9rem, 4vw, 3rem); ' +
    'overflow-wrap: anywhere; }');
  AppendLine(Result, '.unit-heading > p:last-child { color: var(--muted); }');
  AppendLine(Result, '.dependency-section, .symbol-group { margin-top: 46px; }');
  AppendLine(Result, '.dependency-list { display: flex; flex-wrap: wrap; gap: 9px; ' +
    'list-style: none; margin: 0; padding: 0; }');
  AppendLine(Result, '.dependency-list li { padding: 7px 11px; border: 1px solid ' +
    'var(--line); border-radius: 7px; background: var(--surface); }');
  AppendLine(Result, '.diagram-overview { position: relative; }');
  AppendLine(Result, '.diagram-toolbar { display: flex; flex-wrap: wrap; ' +
    'align-items: center; gap: 8px 12px; margin: 0 0 12px; }');
  AppendLine(Result, '.diagram-toolbar[hidden], .diagram-help[hidden] { ' +
    'display: none; }');
  AppendLine(Result, '.diagram-control-group { display: inline-flex; ' +
    'align-items: center; gap: 6px; }');
  AppendLine(Result, '.diagram-tool-label { color: var(--muted); ' +
    'font-size: .78rem; font-weight: 750; letter-spacing: .04em; ' +
    'text-transform: uppercase; }');
  AppendLine(Result, '.diagram-toolbar button { min-height: 36px; padding: ' +
    '6px 10px; border: 1px solid var(--line); border-radius: 9px; ' +
    'background: var(--surface); color: var(--text); font: inherit; ' +
    'font-size: .82rem; font-weight: 700; cursor: pointer; }');
  AppendLine(Result, '.diagram-toolbar button:hover:not(:disabled) { ' +
    'border-color: var(--accent); color: var(--accent); }');
  AppendLine(Result, '.diagram-toolbar button:focus-visible, ' +
    '.architecture-diagram:focus-visible { outline: 3px solid ' +
    'color-mix(in srgb, var(--accent) 45%, transparent); ' +
    'outline-offset: 2px; }');
  AppendLine(Result, '.diagram-toolbar button:disabled { opacity: .42; ' +
    'cursor: not-allowed; }');
  AppendLine(Result, '.diagram-icon-button { width: 36px; padding-inline: ' +
    '0 !important; }');
  AppendLine(Result, '.diagram-zoom-status { min-width: 4.25rem; color: ' +
    'var(--muted); font-size: .82rem; font-variant-numeric: tabular-nums; ' +
    'text-align: center; }');
  AppendLine(Result, '.diagram-help { margin: 0 0 12px; color: ' +
    'var(--muted); font-size: .82rem; }');
  AppendLine(Result, '.architecture-diagram { overflow: auto; max-height: ' +
    'min(72vh, 720px); padding: 20px; border: 1px solid var(--line); ' +
    'border-radius: 16px; background: var(--surface); ' +
    'overscroll-behavior: contain; }');
  AppendLine(Result, '.architecture-diagram[data-diagram-interactive] { ' +
    'cursor: grab; }');
  AppendLine(Result, '.architecture-diagram[data-diagram-dragging] { ' +
    'cursor: grabbing; user-select: none; }');
  AppendLine(Result, '.architecture-diagram[data-diagram-rendering] { position: ' +
    'absolute; width: 100%; visibility: hidden; pointer-events: none; }');
  AppendLine(Result, '.architecture-diagram pre.mermaid { overflow: visible; ' +
    'margin: 0; padding: 0; background: transparent; color: inherit; ' +
    'white-space: pre-wrap; }');
  AppendLine(Result, '.architecture-diagram svg { display: block; max-width: 100%; ' +
    'height: auto; margin: 0 auto; transform-origin: top left; }');
  AppendLine(Result, '.diagram-fallback { margin-top: 14px; padding: 0 16px; ' +
    'border: 1px solid var(--line); border-radius: 12px; background: ' +
    'var(--surface); }');
  AppendLine(Result, '.diagram-fallback summary { padding: 12px 0; ' +
    'font-weight: 700; cursor: pointer; }');
  AppendLine(Result, '.diagram-fallback ul { margin: 0 0 16px; }');
  AppendLine(Result, '.diagram-fallback p { margin: 0 0 16px; color: ' +
    'var(--muted); }');
  AppendLine(Result, '.symbol { margin:0 0 24px; padding:28px; border:1px solid var(--line); border-radius:10px; background:var(--surface); }');
  AppendLine(Result, '.symbol:target { border-color:var(--link); box-shadow:inset 4px 0 var(--link); }');
  AppendLine(Result, '.symbol-heading { display: flex; align-items: start; ' +
    'justify-content: space-between; gap: 20px; }');
  AppendLine(Result, '.symbol-heading h3 { margin: 7px 0 0; font-size: clamp(1.125rem, 2vw, 1.4rem); line-height:1.35; ' +
    'overflow-wrap: anywhere; }');
  AppendLine(Result, '.kind-badge { display: inline-block; padding: 3px 8px; ' +
    'border-radius: 999px; color: var(--accent-ink); ' +
    'background: color-mix(in srgb, var(--accent-2) 10%, transparent); font-size: .75rem; ' +
    'font-weight: 800; letter-spacing: .07em; text-transform: uppercase; }');
  AppendLine(Result, '.note-heading:focus-visible, #unit-sections:focus-visible { outline: 2px solid var(--link); outline-offset: 3px; }');
  AppendLine(Result, '.permalink { color: var(--muted); font-size: 1.15rem; ' +
    'font-weight: 700; text-decoration: none; }');
  AppendLine(Result, '.symbol-meta { display: flex; flex-wrap: wrap; gap: 8px 20px; ' +
    'margin: 16px 0; color: var(--muted); font-size: .82rem; }');
  AppendLine(Result, '.declaration a { color: #90e6da; text-decoration-color: #68bdb7; }');
  AppendLine(Result, '.declaration a:hover, .declaration a:focus-visible { color: white; text-decoration-thickness: 2px; }');
  AppendLine(Result, '.declaration a:focus-visible { outline: 2px solid #90e6da; }');
  AppendLine(Result, '.enum-values h4 { margin: 24px 0 8px; }');
  AppendLine(Result, '.enum-values > ul { list-style: none; padding: 0; margin: 0; }');
  AppendLine(Result, '.enum-values > ul > li { border-top: 1px solid var(--line); padding: 4px 12px; overflow-wrap: anywhere; }');
  AppendLine(Result, '.enum-values > ul > li > a:first-child { display: inline-block; min-height: 44px; padding: 9px 0; font-weight: 600; }');
  AppendLine(Result, '.enum-owner { display: none; }');
  AppendLine(Result, '.enum-values li:target .enum-owner { display: inline-block; padding-left: 1em; max-width: 100%; font-size: .85rem; }');
  AppendLine(Result, '.enum-values li:target { background: var(--surface-2); outline: 2px solid var(--accent); outline-offset: 3px; }');
  AppendLine(Result, '.enum-values .prose > :first-child { margin-top: 0; }');
  AppendLine(Result, '.enum-values .prose > :last-child { margin-bottom: 10px; }');
  AppendLine(Result, '.member-list, .parent-link { overflow-wrap: anywhere; }');
  AppendLine(Result, '.member-list h4 { margin: 24px 0 8px; font-size: 1.05rem; }');
  AppendLine(Result, '.member-list ul { list-style: none; padding: 0; margin: 0; }');
  AppendLine(Result, '.member-list li { display: grid; grid-template-columns: minmax(0, 1fr) auto; align-items: baseline; }');
  AppendLine(Result, '.member-list li { column-gap: 16px; padding: 5px 0; border-top: 1px solid var(--line); }');
  AppendLine(Result, '.member-list li > a { display: block; width: fit-content; max-width: 100%; padding: 10px 0; min-height: 44px; }');
  AppendLine(Result, '.member-list li > a code { font-weight: 600; }');
  AppendLine(Result, '.member-list small { color: var(--muted); font-size: .875rem; }');
  AppendLine(Result, '.member-list p { grid-column: 1 / -1; max-width: 70ch; margin: -4px 0 8px; font-size: .94rem; }');
  AppendLine(Result, '.member-jump { display: inline-block; padding: 10px 0; min-height: 44px; }');
  AppendLine(Result, '.parent-link { font-size: .9rem; }');
  AppendLine(Result, '.type-relationships { margin: 12px 0; font-size: .9rem; }');
  AppendLine(Result, '.type-relationships ul { margin: 6px 0 0; }');
  AppendLine(Result, 'pre { overflow: auto; margin: 18px 0; padding: 18px; ' +
    'border-radius: 13px; background: var(--code); color: #eef2ff; line-height: 1.55; }');
  AppendLine(Result, 'pre code { font-size: .84rem; }');
  AppendLine(Result, '.notice { margin: 18px 0; padding: 12px 15px; ' +
    'border: 1px solid var(--warning-line); border-radius: 8px; ' +
    'background: var(--warning-bg); color: var(--warning-text); }');
  AppendLine(Result, '.deprecated { border-color: var(--danger-line); ' +
    'background: var(--danger-bg); color: var(--danger-text); }');
  AppendLine(Result, '.prose { max-width: 72ch; overflow-wrap: anywhere; }');
  AppendLine(Result, '.prose blockquote { margin-left: 0; padding-left: 18px; ' +
    'border-left: 3px solid var(--line); color: var(--muted); }');
  AppendLine(Result, '.math-display { overflow-x: auto; margin: 20px 0; padding: 18px; ' +
    'border: 1px solid var(--line); border-radius: 12px; background: var(--surface-2); ' +
    'font-family: "Cambria Math", serif; white-space: pre-wrap; text-align: center; }');
  AppendLine(Result, '.math-inline { font-family: "Cambria Math", serif; }');
  AppendLine(Result, '.math-display[data-math-rendered="true"] { white-space: normal; }');
  AppendLine(Result, '.math-inline[data-math-rendered="true"] { font-family: inherit; }');
  AppendLine(Result, '.math-error { color: var(--error-text); ' +
    'text-decoration: underline dotted; text-underline-offset: .18em; }');
  AppendLine(Result, '.math-display.math-error { text-align: left; }');
  AppendLine(Result, '.directive-section { margin-top: 22px; }');
  if AProject.PasDocConverted > 0 then
  begin
    AppendLine(Result, '.parameter-type{display:block;color:var(--muted);margin-top:.25rem}' +
      '.directive-section td{vertical-align:top;overflow-wrap:anywhere}' +
      '@media(max-width:600px){.directive-section :is(table,tbody,tr,td){display:block}' +
      '.directive-section thead{position:absolute;clip-path:inset(50%);width:1px;height:1px;overflow:hidden}' +
      '.directive-section td:first-child{padding-bottom:.25rem;border:0}' +
      '.directive-section td+td{padding-top:.25rem}' +
      '.parameter-type{display:inline;margin-left:.65rem}}');
  end;

  AppendLine(Result, '.directive-section h4 { margin-bottom: 9px; }');
  AppendLine(Result, '.directive-section .table-shell { border-radius: 11px; }');
  AppendLine(Result, '.muted { color: var(--muted); }');
  AppendLine(Result, '.site-footer { padding: 28px 0; border-top: 1px solid ' +
    'var(--line); color: var(--muted); font-size: .82rem; }');
  AppendLine(Result, '.sr-only { position: absolute; width: 1px; height: 1px; ' +
    'padding: 0; margin: -1px; overflow: hidden; clip: rect(0,0,0,0); ' +
    'white-space: nowrap; border: 0; }');
  AppendLine(Result, '.header-tools { display: flex; align-items: center; ' +
    'justify-content: flex-end; gap: 18px; min-width: 0; }');
  AppendLine(Result, '.site-nav { display: flex; align-items: center; ' +
    'gap: 2px; }');
  AppendLine(Result, '.site-nav a { padding: 7px 10px; border-radius: 9px; ' +
    'color: var(--muted); font-size: .86rem; font-weight: 700; ' +
    'text-decoration: none; white-space: nowrap; }');
  AppendLine(Result, '.site-nav a:hover { color: var(--text); ' +
    'background: var(--surface-2); }');
  AppendLine(Result, '.site-nav a[aria-current="page"] { color: var(--link); }');
  AppendLine(Result, '.theme-control { display: flex; align-items: center; ' +
    'gap: 8px; color: var(--muted); font-size: .72rem; font-weight: 750; ' +
    'letter-spacing: .05em; text-transform: uppercase; white-space: nowrap; }');
  AppendLine(Result, '.theme-control[hidden] { display: none; }');
  AppendLine(Result, '.theme-control select { height: 34px; padding: 0 8px; ' +
    'border: 1px solid var(--line); border-radius: 8px; background: ' +
    'var(--surface); color: var(--text); font: inherit; font-size: .84rem; ' +
    'font-weight: 600; letter-spacing: normal; text-transform: none; }');
  AppendLine(Result, '.browse-section { display: grid; grid-template-columns: ' +
    'repeat(auto-fit, minmax(min(100%, 180px), 1fr)); gap: 12px; }');
  AppendLine(Result, '.browse-section .section-heading { grid-column: 1 / -1; ' +
    'margin-bottom: 2px; }');
  AppendLine(Result, '.browse-card { display: flex; align-items: center; justify-content: space-between; ' +
    'gap: 8px; padding: 16px; border: 1px solid var(--line); border-radius: 10px; ' +
    'background: var(--surface); color: var(--text); text-decoration: none; }');
  AppendLine(Result, '.browse-card:hover { border-color: var(--accent); }');
  AppendLine(Result, '.browse-count { font-variant-numeric: tabular-nums; color: var(--muted); }');
  AppendLine(Result, '.symbol-index { margin-top: 8px; }');
  AppendLine(Result, '.symbol-index-heading { margin: 34px 0 24px; }');
  AppendLine(Result, '.symbol-index-heading h1 { margin: 0; ' +
    'font-size: clamp(1.9rem, 4vw, 3rem); }');
  AppendLine(Result, '.symbol-index-heading > p { color: var(--muted); }');
  AppendLine(Result, '.letter-bar { display: flex; flex-wrap: wrap; gap: 4px; ' +
    'margin: 18px 0 20px; }');
  AppendLine(Result, '.letter-bar a { display: inline-grid; place-items: ' +
    'center; min-width: 36px; height: 36px; padding: 0 6px; border: 1px solid ' +
    'var(--line); border-radius: 8px; color: var(--muted); font-size: .8rem; ' +
    'font-weight: 700; text-decoration: none; }');
  AppendLine(Result, '.letter-bar a[hidden] { display: none; }');
  AppendLine(Result, '.letter-bar a:hover { color: var(--accent); ' +
    'border-color: var(--accent); }');
  AppendLine(Result, '.symbol-filters { display: flex; flex-wrap: wrap; gap: ' +
    '8px; margin: 0 0 18px; padding: 0; border: 0; }');
  AppendLine(Result, '.symbol-filters legend { margin-bottom:6px; color: var(--muted); ' +
    'font-size: .76rem; font-weight: 800; letter-spacing: .05em; ' +
    'text-transform: uppercase; }');
  AppendLine(Result, '.symbol-filters label { min-height:44px; display: inline-flex; ' +
    'align-items: center; gap: 7px; padding: 7px 11px; border: 1px solid ' +
    'var(--line); border-radius: 7px; background: var(--surface); ' +
    'color: var(--text); font-size: .84rem; font-weight: 650; cursor: pointer; }');
  AppendLine(Result, '.symbol-filters label:has(input:checked) { ' +
    'border-color: var(--accent); background: color-mix(in srgb, ' +
    'var(--accent) 10%, var(--surface)); }');
  AppendLine(Result, '.symbol-filters input { accent-color: var(--accent); }');
  AppendLine(Result, '.symbol-status { margin: 0 0 20px; color: var(--muted); ' +
    'font-size: .86rem; }');
  AppendLine(Result, '.symbol-letter { margin: 0 0 34px; }');
  AppendLine(Result, '.symbol-letter h2 { display: flex; align-items: center; ' +
    'gap: 14px; margin: 0 0 14px; font-size: 1.5rem; }');
  AppendLine(Result, '.symbol-letter h2::after { content: ""; flex: 1; ' +
    'height: 1px; background: var(--line); }');
  AppendLine(Result, '.symbol-index-list { display: grid; grid-template-columns: ' +
    'repeat(2, minmax(0, 1fr)); gap: 8px 22px; list-style: none; margin: 0; ' +
    'padding: 0; }');
  AppendLine(Result, '.symbol-index-entry { display: grid; grid-template-columns: minmax(0, 1fr) auto;');
  AppendLine(Result, '  align-items: center; gap: 0 12px; padding: 9px 10px; border-radius: 9px; }');
  AppendLine(Result, '.symbol-index-entry:hover { background: var(--surface-2); }');
  AppendLine(Result, '.symbol-index-entry[hidden] { display: none; }');
  AppendLine(Result, '.symbol-index-entry a { grid-column: 1; grid-row: 1; overflow-wrap: anywhere; }');
  AppendLine(Result, '.symbol-index-entry code { font-weight: 700; }');
  AppendLine(Result, '.symbol-index-unit { grid-column: 1; color: var(--muted); font-size: .84rem; overflow-wrap: anywhere; }');
  AppendLine(Result, '.symbol-index-entry .kind-badge { grid-column: 2; grid-row: 1 / 3; }');
  AppendLine(Result, '.diagnostics, .breadcrumb, .symbol-meta, .unit-heading, .site-footer, .project-intro { overflow-wrap: anywhere; }');
  AppendLine(Result, '.site-nav a[aria-current="page"] { background: color-mix(in srgb,var(--accent) 9%,var(--surface)); }');
  AppendLine(Result, '.site-search::before { content:""; position:absolute; width:12px; height:12px; border:2px solid var(--muted); border-radius:50%; left:14px; top:12px; pointer-events:none; }');
  AppendLine(Result, '.site-search::after { content:""; position:absolute; width:8px; height:2px; background:var(--muted); transform:rotate(45deg); left:25px; top:27px; pointer-events:none; }');
  AppendLine(Result, '.site-search input[type=search] { padding-left:42px; }');
  AppendLine(Result, '.search-shortcut { position:absolute; top:8px; right:10px; color:var(--muted); background:var(--surface); border:1px solid var(--line); border-radius:5px; padding:0 7px; pointer-events:none; }');
  AppendLine(Result, '.site-search:focus-within .search-shortcut, .site-search input:not(:placeholder-shown) ~ .search-shortcut { display:none; }');
  AppendLine(Result, '.search-result strong { font-size:1.025rem; }');
  AppendLine(Result, '.search-result small { font-size:.9rem; }');
  AppendLine(Result, '.search-result span { color:var(--accent-ink); font-weight:700; }');
  AppendLine(Result, '.project-intro { position:relative; isolation:isolate; overflow:hidden; padding:clamp(22px,3.5vw,52px); border-radius:16px; background:color-mix(in srgb,var(--accent) 8%,var(--surface)); }');
  AppendLine(Result, '.project-intro::before, .project-intro::after { content:""; position:absolute; inset:0 0 0 auto; width:32%; z-index:-1; mask:var(--threads) right center / 100% 100% no-repeat; background:var(--accent); opacity:.74; }');
  AppendLine(Result, '.project-intro::after { transform:scaleY(-1); background:var(--accent-2); }');
  AppendLine(Result, '.project-intro h1 { letter-spacing:-.038em; line-height:1.12; }');
  AppendLine(Result, '.unit-directory .unit-list li > div { min-width:0; }');
  AppendLine(Result, '.unit-list li small { font-variant-numeric:tabular-nums; color:var(--accent-ink); }');
  AppendLine(Result, '.unit-link, .symbol-index-entry a { text-decoration:none; }');
  AppendLine(Result, '.unit-link:hover, .symbol-index-entry a:hover { text-decoration:underline; }');
  AppendLine(Result, '.unit-link::after { content:""; width:.38em; height:.38em; border:solid currentColor; border-width:2px 2px 0 0; transform:rotate(45deg); flex:none; margin:3px .25em 0 .6em; }');
  AppendLine(Result, '.unit-link { max-width:100%; line-height:1.4; }');
  AppendLine(Result, '.browse-card:hover { color:var(--link); background:var(--surface-2); }');
  AppendLine(Result, '.unit-reading { min-width:0; }');
  AppendLine(Result, '.unit-heading h1 code { font-family:inherit; letter-spacing:-.034em; }');
  AppendLine(Result, '.unit-heading p:last-child { font-size:.9rem; margin:8px 0; }');
  AppendLine(Result, '.unit-reading > .prose { font-size:1.0625rem; line-height:1.72; }');
  AppendLine(Result, '.dependency-section:has(> .muted) { margin-top:24px; display:flex; align-items:baseline; gap:10px; color:var(--muted); }');
  AppendLine(Result, '.dependency-section:has(> .muted) :is(h2,p) { font-size:.9rem; margin:0; }');
  AppendLine(Result, '.dependency-section:has(> .muted) .group-heading { margin:0; }');
  AppendLine(Result, '.dependency-section:has(> .muted) .group-heading span { display:none; }');
  AppendLine(Result, '.symbol-group .group-heading { justify-content:flex-start; gap:12px; }');
  AppendLine(Result, '.symbol-group .group-heading::after { content:""; height:1px; background:var(--line); flex:1; align-self:center; }');
  AppendLine(Result, '.symbol .kind-badge { border-radius:4px; }');
  AppendLine(Result, '.unit-outline { min-width:0; color:var(--text); border-top:1px solid var(--line); padding:4px; }');
  AppendLine(Result, '.index-controls { display:flex; align-items:flex-start; flex-wrap:wrap; gap:12px 28px; margin:20px 0; }');
  AppendLine(Result, '.index-controls .symbol-filters { min-width:0; margin:0; }');
  AppendLine(Result, '.index-query { display:grid; gap:6px; color:var(--muted); font-size:.76rem; font-weight:800; text-transform:uppercase; letter-spacing:.05em; width:min(100%,20rem); }');
  AppendLine(Result, '.index-query input { min-height:44px; font-weight:400; }');
  AppendLine(Result, '.index-query input::placeholder, .unit-outline input::placeholder { color:var(--muted); opacity:1; }');
  AppendLine(Result, '@media print {');
  AppendLine(Result, '  .site-header, .unit-navigation, .index-controls, .letter-bar { display:none !important; }');
  AppendLine(Result, '  .unit-layout { display:block !important; }');
  AppendLine(Result, '  .symbol { break-inside:avoid; }');
  AppendLine(Result, '}');
  AppendLine(Result, '.unit-outline summary { font-weight:700; font-size:.9rem; padding:10px 0; cursor:pointer; }');
  AppendLine(Result, '.index-query input, .unit-outline input, .unit-outline button { width:100%; padding:9px 12px; background:var(--surface); color:var(--text); border:1px solid var(--muted); font:inherit; font-size:.9rem; border-radius:7px; }');
  AppendLine(Result, '.unit-outline button { cursor:pointer; color:var(--link); font-weight:600; }');
  AppendLine(Result, '.unit-outline [role=status]:not(:empty) { margin:8px 0; font-size:.85rem; color:var(--muted); }');
  AppendLine(Result, '.unit-outline ul { list-style:none; padding:0; margin:10px 0; }');
  AppendLine(Result, '.unit-outline a { display:block; color:var(--text); font:.875rem/1.55 ui-monospace,Consolas,monospace; padding:7px 10px; border-left:2px solid var(--line); overflow-wrap:anywhere; text-decoration:none; }');
  AppendLine(Result, '.unit-outline a:hover, .unit-outline a[aria-current] { background:color-mix(in srgb,var(--accent) 9%,var(--surface)); color:var(--link); border-color:currentColor; }');
  AppendLine(Result, '.unit-outline small { display:block; font-size:.8rem; color:var(--muted); }');
  AppendLine(Result, '@media (min-width: 761px) {');
  AppendLine(Result, '  .project-intro { padding-right:34%; }');
  AppendLine(Result, '  .project-intro { --threads:url("data:image/svg+xml,%3Csvg%20xmlns%3D%22http%3A//www.w3.org/2000/svg%22%20viewBox%3D%220%200%20400%20200%22%20preserveAspectRatio%3D%22none%22%3E%3Cpath%20d%3D%22M30%20-6%20C%20200%20-6%20130%20188%20420%20188%20M38%20-12%20C%20206%20-12%20136%20183%20426%20183%20M46%20-18%20C%20212%20-18%20142%20178%20432%20178%20M54%20-24%20C%20218%20-24%20148%20173%20438%20173%20M62%20-30%20C%20224%20-30%20154%20168%20444%20168%20M70%20-36%20C%20230%20-36%20160%20163%20450%20163%20M78%20-42%20C%20236%20-42%20166%20158%20456%20158%20M86%20-48%20C%20242%20-48%20172%20153%20462%20153%20M94%20-54%20C%20248%20-54%20178%20148%20468%20148%20M102%20-60%20C%20254%20-60%20184%20143%20474%20143%20M110%20-66%20C%20260%20-66%20190%20138%20480%20138%20M118%20-72%20C%20266%20-72%20196%20133%20486%20133%20M126%20-78%20C%20272%20-78%20202%20128%20492%20128%20M134%20-84%20C%20278%20-84%20208%20123%20498%20123%22%20fill%3D%22none%22%20stroke%3D%22black%22%20stroke-width%3D%222.3%22/%3E%3C/svg%3E"); }');
  AppendLine(Result, '}');
  AppendLine(Result, '@media (min-width: 1000px) {');
  AppendLine(Result, '  .main-content:has(> .project-intro):has(> .browse-section) { display:grid; grid-template-columns:minmax(0,1fr) 300px; column-gap:64px; align-items:start; }');
  AppendLine(Result, '  .main-content > :is(.project-intro,.index-section) { grid-column:1/-1; min-width:0; }');
  AppendLine(Result, '  .main-content > .unit-directory { grid-column:1; }');
  AppendLine(Result, '  .main-content > .browse-section { grid-column:2; grid-template-columns:1fr; gap:0; }');
  AppendLine(Result, '  .browse-section .section-heading { margin-bottom:18px; }');
  AppendLine(Result, '  .browse-section .section-heading p { display:none; }');
  AppendLine(Result, '  .browse-card { background:transparent; border:0; border-bottom:1px solid var(--line); border-radius:0; padding:13px 4px; }');
  AppendLine(Result, '  .browse-card:first-of-type { border-top:1px solid var(--line); }');
  AppendLine(Result, '  .browse-count { color:var(--link); font-weight:650; }');
  AppendLine(Result, '  .unit-layout { display:grid; grid-template-columns:clamp(250px,23vw,300px) minmax(0,1fr); gap:clamp(30px,4vw,66px); align-items:start; margin-top:32px; }');
  AppendLine(Result, '  .unit-navigation { display:block; position:sticky; top:94px; max-height:calc(100vh - 110px); overflow:auto; scrollbar-width:thin; padding:5px 20px 5px 4px; border-right:1px solid var(--line); margin:0; }');
  AppendLine(Result, '  .unit-switcher-panel { position:static; min-width:0; margin-top:8px; box-shadow:none; }');
  AppendLine(Result, '  .unit-switcher summary { display:grid; grid-template-columns:auto minmax(0,1fr); gap:2px 8px; }');
  AppendLine(Result, '  .unit-switcher-current { grid-column:2; margin-left:0; text-align:left; }');
  AppendLine(Result, '  .page-navigator { display:block; padding:20px 4px 14px; }');
  AppendLine(Result, '  .page-navigator ul { display:block; margin-top:6px; }');
  AppendLine(Result, '  .page-navigator a { display:block; padding:5px 0; overflow-wrap:anywhere; text-decoration:none; }');
  AppendLine(Result, '  .page-navigator a:hover { text-decoration:underline; }');
  AppendLine(Result, '  .unit-heading { margin:0 0 20px; }');
  AppendLine(Result, '}');
  AppendLine(Result, '@media (max-width: 999px) {');
  AppendLine(Result, '  .unit-outline { grid-column:1/-1; }');
  AppendLine(Result, '  .index-query input, .unit-outline input { font-size:1rem; }');
  AppendLine(Result, '  .unit-outline a, .page-navigator a, .unit-outline button { min-height:44px; display:flex; flex-direction:column; justify-content:center; }');
  AppendLine(Result, '  .unit-outline button[hidden] { display:none; }');
  AppendLine(Result, '  .unit-outline ul { max-height:40vh; overflow:auto; }');
  AppendLine(Result, '  .unit-navigation { gap:8px; }');
  AppendLine(Result, '  .unit-heading { margin:18px 0; }');
  AppendLine(Result, '  .search-shortcut { display:none; }');
  AppendLine(Result, '}');
  AppendLine(Result, '@media (max-width: 760px) {');
  AppendLine(Result, '  .project-intro { border-left:4px solid var(--accent); border-radius:0 10px 10px 0; }');
  AppendLine(Result, '  .project-intro::before, .project-intro::after { display:none; }');
  AppendLine(Result, '  .unit-directory { margin-top:28px; }');
  AppendLine(Result, '  .unit-list li small { font-size:.82rem; }');
  AppendLine(Result, '  .page-navigator ul { gap:0 16px; }');
  AppendLine(Result, '  .unit-outline summary { min-height:44px; }');
  AppendLine(Result, '}');
  AppendLine(Result, '@media (max-width: 960px) {');
  AppendLine(Result, '  html { scroll-padding-top: 12px; }');
  AppendLine(Result, '  .site-header { position: relative; }');
  AppendLine(Result, '  .header-inner { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 8px 16px; padding: 10px 0; }');
  AppendLine(Result, '  .header-tools { display: contents; }');
  AppendLine(Result, '  .site-nav { grid-area: 2 / 1; }');
  AppendLine(Result, '  .site-search { grid-column: 1 / -1; width: 100%; }');
  AppendLine(Result, '  .search-panel { width: 100%; }');
  AppendLine(Result, '  .theme-control { grid-area: 2 / 2; justify-self: end; }');
  AppendLine(Result, '  .brand { grid-column: 1 / -1; }');
  AppendLine(Result, '}');
  AppendLine(Result, '@media (max-width: 760px) {');
  AppendLine(Result, '  .shell { width: min(100% - 24px, 1180px); }');
  AppendLine(Result, '  .brand small { display: none; }');
  AppendLine(Result, '  .symbol-index-list { grid-template-columns: 1fr; }');
  AppendLine(Result, '  .letter-bar a { min-width: 44px; height: 44px; }');
  AppendLine(Result, '  .symbol-index-entry { position: relative; border-bottom: 1px solid var(--line); border-radius: 0; }');
  AppendLine(Result, '  .symbol-index-entry a::after { content: ""; position: absolute; inset: 0; }');
  AppendLine(Result, '  .site-nav a, .page-navigator a { display: inline-flex; align-items: center; min-height: 44px; }');
  AppendLine(Result, '  .theme-control select, .search-filters select, .site-search input { height: 44px; font-size: 1rem; }');
  AppendLine(Result, '  .main-content { padding-top: 28px; }');
  AppendLine(Result, '  .prose pre code.language-pascal { white-space: pre-wrap; overflow-wrap: anywhere; }');
  AppendLine(Result, '  .unit-navigation { grid-template-columns: 1fr; }');
  AppendLine(Result, '  .browse-section { grid-template-columns: ' +
    'repeat(2, minmax(0, 1fr)); }');
  AppendLine(Result, '  .unit-list li:not([hidden]) { flex-direction: column; gap: 6px; }');
  AppendLine(Result, '  .index-section { margin-top: 28px; }');
  AppendLine(Result, '  .section-heading { align-items: start; flex-direction: column; }');
  AppendLine(Result, '  .member-list li { grid-template-columns: minmax(0, 1fr); }');
  AppendLine(Result, '  .member-list small { margin: -6px 0 6px; }');
  AppendLine(Result, '  .member-list p { margin-top: 0; }');
  AppendLine(Result, '  .search-result { grid-template-columns: minmax(0, 1fr); }');
  AppendLine(Result, '  .symbol { padding: 20px; }');
  AppendLine(Result, '  .symbol-meta { display: grid; }');
  AppendLine(Result, '  .declaration { padding-inline: 12px; white-space: pre-wrap; overflow-wrap: anywhere; }');
  AppendLine(Result, '  .diagram-toolbar { align-items: flex-start; }');
  AppendLine(Result, '  .diagram-control-group { flex-wrap: wrap; }');
  AppendLine(Result, '  .architecture-diagram { max-height: 65vh; padding: 12px; }');
  AppendLine(Result, '}');
  AppendLine(Result, '@media (max-width: 480px) {');
  AppendLine(Result, '  .header-inner { gap: 4px 8px; }');
  AppendLine(Result, '  .theme-control label { position: absolute; clip-path: inset(50%); width: 1px; overflow: hidden; }');
  AppendLine(Result, '  .site-nav a { padding: 6px; }');
  AppendLine(Result, '  .theme-control select { padding: 0 4px; }');
  AppendLine(Result, '  .search-filters { grid-template-columns: 1fr; }');
  AppendLine(Result, '  .search-result { grid-template-columns: minmax(0, 1fr); }');
  AppendLine(Result, '  .search-result span { grid-row: 2; }');
  AppendLine(Result, '  .unit-switcher-panel { position: static; width: 100%; ' +
    'min-width: 0; margin-top: 8px; box-shadow: none; }');
  AppendLine(Result, '  .page-navigator { align-items: flex-start; ' +
    'flex-direction: column; }');
  AppendLine(Result, '  .browse-section { grid-template-columns: 1fr; }');
  AppendLine(Result, '  .browse-card { padding: 14px 16px; }');
  AppendLine(Result, '  .symbol-index-entry { gap: 4px 8px; }');
  AppendLine(Result, '  .symbol-index-entry a { grid-column: 1 / -1; }');
  AppendLine(Result, '  .symbol-index-entry .kind-badge { grid-row: 2; }');
  AppendLine(Result, '}');
end;

end.
