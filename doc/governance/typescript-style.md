# Xmip TypeScript style

The companion to `rust-style.md`, `powershell-style.md` and `dotnet-style.md`.
TypeScript is in the estate for one reason: VS Code's extension host runs
nothing else. It lives in the VS Code extension alone, `xmip-core-gui-vscode`'s
`extension/`, and there it is a thin client of the Rust language server,
`xmip-lsp` (ADR-0014, amendments 2026-09-10 and 2026-10-22). No JavaScript is
written by hand: what runs is the compiler's output, never tracked
(`test/JavaScript.Test.ps1`). dprint decides layout and this document does not
repeat it. What is here is how the TypeScript is written, each rule from
TypeScript's, VS Code's or MDN's own pages, named beside it. A rule the
compiler checks names the diagnostic that proves it: each was drawn from
TypeScript 7.0.2 and 7.1.1-rc on 2026-12-09, from a file that breaks it.

## 1. A file has one subject

As `rust-style.md` section 1: one module per file, named for what it defines,
at most 400 lines and 100 columns. A file exports only what another file
imports (TypeScript coding guidelines, *Types*).

## 2. The newest TypeScript and ECMAScript

The build is TypeScript's native compiler at its latest release
(CONTRIBUTING, toolchain): 7.0, stable since 2026-07-08, the Go port of the
compiler. Its notes (*Announcing TypeScript 7.0*) and those of the releases
before it set the defaults the settings in section 8 build on: `strict` on,
`types` empty, `rootDir` the project's folder, `noUncheckedSideEffectImports`
on, and every option 6.0 deprecated an error (`baseUrl`, `outFile`,
`moduleResolution node10`, `target es5`, `esModuleInterop false`). 7.1 is a
release candidate since 2026-12-04 (`es2026`, import attributes on ambient
modules, the compiler's API again); 6.0 brought `es2025` and Temporal; 5.9
the short `tsc --init` whose settings section 8 takes.

- **ES modules.** `"type": "module"` and `"module": "nodenext"`, as
  *Choosing Compiler Options* gives for code run in Node.js and for native
  browser modules alike; a relative import names the file the build emits,
  `./commands.js` (TS2835). VS Code loads an ES module entry point since 1.100
  (microsoft/vscode#130367, closed 2026-07-06). A CommonJS package cannot
  follow the next two rules: `verbatimModuleSyntax` refuses its `import`
  (TS1295, TS1287), and the `import x = require()` it would take instead is
  not erasable (TS1294).
- **`import type`** for what is only a type, so the emitted import is the one
  written (`verbatimModuleSyntax`, TS1484).
- **Only erasable syntax** (TypeScript 5.8, `erasableSyntaxOnly`, TS1294): no
  `enum` (a union of string literals), no `namespace` (a module), no
  parameter property (a field assigned in the constructor).
- **A class's own state is ECMAScript private**, `#client`, kept private at
  run time and emitted as written, never the compile-time `private`.
- **The standard library first:** `structuredClone`, never a JSON round trip
  (MDN, *Spread syntax*: *no native operation in JavaScript does a deep clone.
  The web API method `structuredClone()` allows deep copying*); `toSorted`
  over sorting a spread copy; `TextEncoder`, never Node's `Buffer`;
  `satisfies` to check a literal and keep its own type. The year's library
  before a hand-made copy: `RegExp.escape`, `Promise.try`, the Set methods,
  the iterator helpers, `Map.groupBy` and `Object.groupBy` (TypeScript 5.4,
  5.5, 5.6 and 6.0 notes).
- **`target` and `lib` are the runtime's year, `es2025`, never `esnext`.**
  VS Code 1.150.0 runs its extension host on Node.js 24.22.3 and its webviews
  on Chromium 150 (microsoft/vscode at 1.150.0, `cgmanifest.json`); `esnext`
  *should be used with caution, since it doesn't mean the same thing between
  different TypeScript versions* (tsconfig reference, `target`). Under
  `es2025` the compiler refuses what Node.js 24 lacks: `Map.getOrInsert`
  (TS2550), `Uint8Array.prototype.toBase64` (TS2339), `Error.isError`
  (TS2550), `Temporal` (TS2304). The webviews' year is raised to `es2026`
  when TypeScript 7.1 is stable; the host's only when VS Code's Node.js has
  what that year adds.
- **`@types/node` is the host's Node.js major**, `^24`: a later major types
  what the host does not have. VS Code types itself against `@types/node`
  24.x (microsoft/vscode at 1.150.0, `package.json`). It is the one package
  kept below its latest major; every other is at its latest release
  (CONTRIBUTING), the language client at 12.

## 3. Names

From TypeScript's coding guidelines (written for its contributors, adopted
here) and the Handbook's *Do's and Don'ts*:

- PascalCase for types and classes; camelCase for functions, properties,
  locals and module constants; no `I` before an interface, no `_` before a
  private member; whole words, a callback's parameter too. A property the
  server's JSON names keeps the server's name (`large_meaning`).
- `string`, `number`, `boolean`, `object`, never `String`, `Number`,
  `Boolean`, `Object`.
- Double quotes; arrow functions, never `function` expressions; a body in
  braces always.

## 4. Types, absence and errors

- **`unknown`, never `any`**: what is not known is `unknown` and narrowed
  where it is used (*Do's and Don'ts*). A callback whose value is ignored
  returns `void`.
- **Absence is `undefined`** (coding guidelines, *null and undefined*), and
  an optional property is absent, never `undefined` (`exactOptionalPropertyTypes`,
  TS2375). `null` is written only where the server's JSON carries it.
- **What may be absent says so:** an element read by index (TS2532), a key a
  type does not declare, read by index (`noPropertyAccessFromIndexSignature`,
  TS4111), an unchecked value (TS18048). The non-null `!` is an exception
  with its reason in a comment beside it.
- **What comes from outside is `readonly`**: the server's answers and the
  webview's messages are read, never changed in place.
- **A switch over a union names every case and ends in `default: return
  value satisfies never`**, so a case added and not handled fails the build
  (TS1360). No case falls into the next (TS7029); every path returns
  (TS2366); nothing stands after a return (TS7027) or under an unused label
  (TS7028); an override says `override` (TS4114); nothing is unused (TS6133).
- **An expected outcome is a value, never a throw.** A parse that does not
  read, a lookup that finds nothing, the server's refusal: each is returned,
  as `undefined` or as a value that says so, and the caller tests it; no
  caller catches an exception to learn it (the owner, 2026-12-09: *.NET
  Exceptions might be expensive, try to avoid them*). The server answers a
  designer's refusal as the request's result, `{ refused }`, so the
  extension reads it like any answer. A `try` stands once, at the edge where
  the unexpected arrives (an event handler, a command), and reports it.
- **A caught value is `unknown`** (`useUnknownInCatchVariables`, TS18046) and
  is narrowed with `instanceof Error` before its message is read.

## 5. Bytes and text: a view, never a copy

The owner, 2026-12-09: *Use .NET Span and Rust equivalent where you can.*
TypeScript's span is a typed-array view (TypeScript 5.7 made every typed
array generic over its buffer, `Uint8Array<ArrayBuffer>`):

- **Bytes only read are a view.** `subarray` *returns a new typed array on the
  same ArrayBuffer store* and *is creating a new view on the existing buffer*
  (MDN, `TypedArray.prototype.subarray`); `slice` *returns a copy* (MDN,
  `TypedArray.prototype.slice`) and is written only where the copy is wanted.
- **Text encoded again and again goes into one buffer**: `encodeInto`
  *takes a string to encode and a destination Uint8Array* and *is
  potentially more performant than the `encode()` method* (MDN,
  `TextEncoder.encodeInto`); the buffer is sized `s.length * 3`, the most it
  can take, and the answer's `written` is the view's end. Bytes handed to an
  API that keeps them, such as a file system's `writeFile`, are their own,
  from `encode`: a buffer used again would change what the API kept.
- **A string of many parts is joined once**: the parts are gathered and
  `join` *returns a new string that is the concatenation of all elements*
  (MDN, `Array.prototype.join`); never `+=` in a loop, each turn of which
  makes a new string (MDN, `String.prototype.concat`: *returns a new
  string*). A fixed few parts are a template literal.
- **A buffer is iterated as it is.** `for...of` over the typed array, never
  over `Array.from` of it, which *creates a new, shallow-copied Array*
  (MDN, `Array.from()`), nor over a spread of it; and nothing large is
  spread into a call, which can *exceed the JavaScript engine's argument
  length limit* (MDN, *Spread syntax*).

## 6. Asynchronous code

- `async` and `await`; no `.then` chain.
- A promise is awaited, or returned. One an API cannot take, from an event
  handler, is marked `void` there and only there.
- `activate` returns its promise; `deactivate` returns the language client's
  `dispose` (vscode-languageclient 8.0.2: *added a LanguageClient#dispose
  method to fully dispose a client*).
- An API that gives a `CancellationToken` has it passed on where the work can
  stop.

## 7. VS Code

From the extension guides at code.visualstudio.com/api:

- **The manifest.** `engines.vscode` is the newest stable VS Code, `^1.150.0`
  (*Publishing Extensions*, *Visual Studio Code compatibility*), and
  `@types/vscode` the newest published. A command has `"category": "Xmip"`
  and a title without the prefix (*Contribution Points*, `commands`: *the
  Command Palette … prefixes commands with their `category`*); one that needs
  an open `.xmip` file is shown in the Command Palette only then, by a
  `menus.commandPalette` `when`. The client's trace is a setting,
  `xmip.trace.server` (`off`, `messages`, `verbose`), which the language
  client reads by itself (*Language Server Extension Guide*, *Logging Support
  for Language Server*).
- **Activation.** A contributed command, custom editor or language activates
  the extension by itself since VS Code 1.74 (*Activation Events*); only what
  no contribution implies is listed, never a `workspaceContains`, and *it is
  best practice to activate only when a user needs your extension*. So a
  `.xmip` file is the extension's own language, `xmip`, with its own language
  configuration and a grammar that includes TOML's: a language the extension
  contributed for every TOML file would start it for every `Cargo.toml`.
- **Workspace trust.** The extension declares
  `capabilities.untrustedWorkspaces`, and a setting that names a program it
  starts or a library it loads is `"scope": "machine"` and listed in
  `restrictedConfigurations` (*Workspace Trust Extension Guide*: *If these
  settings are overridden by a malicious workspace, they could be used as an
  attack vector*; *Contribution Points*, `scope`: *machine … an installation
  path which shouldn't be shared across machines*).
- **Settings changed.** The server is started again only for a setting it is
  started with, each tested by `affectsConfiguration`; a setting read when a
  command runs restarts nothing.
- **Inputs and notifications.** An input box has a `placeHolder`, an example
  of what to type (UX guidelines, *Quick Picks*: *Don't … use inputs without
  a placeholder*). A notification that asks for a setting offers to open it,
  `workbench.action.openSettings` with the setting's ID (UX guidelines,
  *Settings*: *Link to setting IDs when needing the user to configure
  specific settings*).
- **Disposables.** Every `Disposable` an API returns is pushed to
  `context.subscriptions`, which are *disposed when this extension is
  deactivated*, or disposed with what owns it: what a custom editor listens
  to goes when its panel's `onDidDispose` fires (*Custom Editor API*: *clean
  up any resources associated with that editor*).
- **The language client** (vscode-languageclient, *Language Server Extension
  Guide*): one `LanguageClient`, started with `await client.start()`, and
  disposed, never only stopped, when it is replaced and in `deactivate`; its
  output is a `LogOutputChannel` (10.0). Each custom request is one
  `RequestType<Params, Result, void>`, declared once, so its method and its
  types are written in one place (a mistyped call is TS2769).
- **Webviews** (*Webview API*, *Security*): *the minimum set of capabilities
  that it needs*: scripts only where they run, `localResourceRoots` the
  extension's own folders, a Content Security Policy of `default-src 'none'`
  with the script by nonce and `webview.cspSource`, nothing inline, nothing
  fetched over the network. `acquireVsCodeApi` *can only be invoked once per
  session* and is kept in one module, *never leaked into the global scope*.
  Colors are VS Code's theme variables, and text sizes are in `em` from
  VS Code's font size, never pixels (*Theming webview content*). What a page
  keeps while hidden, what is chosen and what is typed and not yet applied,
  is kept with `setState` and read back with `getState`, *the preferred way
  to persist state*; never `retainContextWhenHidden`, which *has high memory
  overhead and should only be used when other persistence techniques will
  not work* (*Persistence*).
- **Every webview is used by keyboard** (UX guidelines, *Webviews*: *Ensure
  your views follow accessibility guidance (color contrast, ARIA labels,
  keyboard navigation)*). What a pointer clicks has `tabindex="0"` and does
  the same on Enter and Space; focus shows, `:focus-visible` drawn in
  `var(--vscode-focusBorder)`, never `outline: none`; a drawing has
  `role="img"` and an `aria-label`.
- **Bundling** is recommended (*Bundling Extensions*: *Loading 100 small
  files is much slower than loading one large file*). The extension is not
  bundled: its build runs without Node.js (ADR-0014, amendment 2026-10-22),
  and the VSIX carries the runtime packages its lock names
  (`Build-XmipExtension`). A bundler with a native program is an open
  problem.
- **The extension holds no rule.** No word list, parse, name or layout that
  the server or the runtime has: it asks `xmip-lsp`, shows the answer and
  applies the text edit it returns. A webview speaks the server's edit
  messages by their names, and nothing else of the file.

## 8. Settings

Both projects, the extension host's (`extension/tsconfig.json`) and the
webviews' (`extension/webview/tsconfig.json`), take `tsc --init`'s
recommended and stricter checks and every check it lists as a style option,
with `module` `nodenext`, `target` and `lib` `es2025` (the webviews' with
`dom`), and `types` `["node"]` for the host alone: `strict`,
`noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`,
`noPropertyAccessFromIndexSignature`, `noImplicitReturns`,
`noImplicitOverride`, `noFallthroughCasesInSwitch`, `noUnusedLocals`,
`noUnusedParameters`, `verbatimModuleSyntax`, `isolatedModules`,
`erasableSyntaxOnly`, `noUncheckedSideEffectImports`, `moduleDetection`
`force` and `skipLibCheck`, and beyond it `allowUnreachableCode` and
`allowUnusedLabels` `false` and `noEmitOnError`, so a build that is refused
leaves nothing behind.

## 9. Tests

The extension's tests are `node:test`, offline, and run in its continuous
integration alone. VS Code's API and the language client are served to the
code under test by a `module.registerHooks` resolve hook, the way VS Code's
own extension host serves `vscode` to an ES module (Node.js 24, *Modules*:
`registerHooks`, a release candidate since 24.13.1; `module.register`
deprecated since 24.15.0). They run on the extension host's Node.js major,
24. A
test imports the hook first and the code it tests after, by `await
import()`: a static import is resolved before any module runs. A stub is
cast to the API's type once, where it is handed to the code under test. A
test waits for the code's work with `setImmediate` from
`node:timers/promises`, which runs once every settled promise has run,
never by counting turns of the microtask queue.

## 10. What this is enforced by

The compiler with the settings above, at every build of the extension
(`Build-XmipExtension`) and at landing; dprint with the root's `dprint.json`
at landing. Each rule no diagnostic checks (`any`, the reason beside a `!`,
an expected outcome thrown, an unawaited promise, names, section 5, section
7) is reviewed by people.
