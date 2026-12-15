# Xmip .NET style

The companion to `rust-style.md` and `powershell-style.md`. It covers C# and
Razor under `module/**/dotnet`, `module/core/operation/powershell/src`,
`module/core/operation/gui/src` and `template/dotnet`. The estate's .NET is
management: the PowerShell module's cmdlets, the GUI (Blazor and MAUI), and
the C# side of the C ABI. The runtime is Rust. `dotnet format` with the
`.editorconfig` files decides layout, and this document does not repeat it.
What is here is how C# is written, each rule from Microsoft's own guidance on
learn.microsoft.com, named beside it. The estate builds on the latest .NET SDK
and the C# version it defaults to, and on its previews until they ship
(CONTRIBUTING, the toolchain).

## 1. A file has one subject

- One public type per file, named for what it defines in the estate's own
  words; a file-scoped `namespace` and the `using` directives above it (C#
  coding conventions).
- A file is at most 400 lines and a line at most 100 columns, tests included,
  as in Rust and PowerShell. A `.razor` file counts whole.
- A component's logic lives in its `Name.razor.cs` partial class, and the
  `.razor` file keeps markup and bindings. No analyzer reads an `@code` block:
  the Razor generator's output is generated code, which the analyzers skip.

## 2. The newest C# language

Code is written to the compiler's idiom, not its author's (What's new in C# 14
and C# 15):

- A value that is one of a closed set of cases is a `union`. A `switch` over
  it names every case and `null`, with no discard arm, so a new case fails the
  build where it is not handled.
- A hierarchy only this assembly extends is `closed`.
- A property that checks its value uses `field`, never a hand-written backing
  field.
- `target?.Member = value` replaces an `if (target is not null)` around an
  assignment.
- Collections are collection expressions, with `with(...)` for a comparer or a
  capacity: `HashSet<string> names = [with(StringComparer.Ordinal), .. found];`.
- Members added to a type the estate does not own are an `extension` block; a
  predicate that reads like a property is an extension property.
- `required` members, not constructors written only to force initialization.
- A lock is a `System.Threading.Lock`, never an `object`; a flag shared
  between threads is changed with `Interlocked`.

## 2a. Spans first

From the Memory<T> and Span<T> usage guidelines and the .NET 9, 10 and 11
libraries pages:

- A synchronous method that reads a buffer takes `ReadOnlySpan<T>`, one that
  writes takes `Span<T>`; `Memory<T>` only where the buffer outlives the call
  (async, stored). A method never uses a `Memory<T>` after it returned or its
  task ended.
- Parsing works on `ReadOnlySpan<char>` or `ReadOnlySpan<byte>` and slices with
  ranges, never `Substring`: `foreach (Range part in span.Split(','))`,
  `SearchValues<T>` for a set of separators, `SequenceEqual` to compare.
- Text the estate sends is UTF-8 and stays UTF-8: a constant is a `u8` literal,
  a number is written with `TryFormat` into a `Span<byte>`, a line with
  `Utf8.TryWrite($"...")`; `Encoding.UTF8.GetBytes` into a new array only where
  an array is kept. JSON is parsed from the UTF-8 bytes, never from a string
  made of them, and read and written through a `JsonSerializerContext`.
- A string-keyed `Dictionary` or `HashSet` read with a span uses
  `GetAlternateLookup<ReadOnlySpan<char>>()`, never `new string(span)` to look
  up.
- A small scratch buffer is `stackalloc` into a `Span<T>`, its size checked and
  capped, never inside a loop; a large or unbounded one is rented
  (`ArrayPool<T>.Shared`), returned by its owner.
- No LINQ on a path a message or a render takes: a loop allocates no
  enumerator and no closure.
- A method taking a variable count takes `params ReadOnlySpan<T>`; a generic
  method that may receive a span says `where T : allows ref struct`.

## 3. Build settings are placed once

- One `Directory.Build.props`, `Directory.Build.targets`,
  `Directory.Packages.props`, `.globalconfig`, `global.json` and
  `nuget.config` at the estate's root serve every .NET project. A project file
  states only what is its own; a module that ships its packages under another
  license (xmip-core-abi) imports the root props and sets that alone.
- Versions are central: a `PackageReference` has no `Version`, and transitive
  versions are pinned. Every project restores with a lock file.
- A preview feature is named once in the root props, conditioned on the
  target and never on the machine that builds. Runtime Async is explicitly
  enabled for `net11.0`, Windows and Android; iOS awaits its build on an
  Apple-silicon Mac with Xcode 27.2 (open problem 590).
  The updated memory-safety rules remain limited to `net11.0`, because
  platform-generated code has not passed those rules (ADR-0014, amendment
  2026-12-14).
- Garbage-collector settings appear nowhere.

## 4. Names

From the Framework Design Guidelines and the C# coding conventions:

- PascalCase for types, members and constants, local constants included;
  camelCase for parameters and locals; an interface starts with `I`.
- An instance field is `_camelCase`, a static field `s_camelCase`, a
  thread-static one `t_camelCase`.
- Keywords, not runtime type names: `string`, never `String`.
- `var` only where the type is written on the same line.
- An asynchronous method ends in `Async`, and its token is
  `cancellationToken`; a synchronous method never ends in `Async`.
- American spelling, and two-letter acronyms in capitals (`IO`). A name that
  mirrors the C header keeps the header's spelling until the header changes,
  so the binding never drifts from it.

## 5. Nullability

- `<Nullable>enable</Nullable>`, and warnings are errors. The null-forgiving
  `!` and `default!` stand only with a comment saying why the compiler cannot
  see it; a Blazor `[Parameter]` or `[Inject]` property is that case.
- An API's null contract is an attribute: `[NotNullWhen(true)]`,
  `[MaybeNullWhen(false)]`, `[MemberNotNull]`.
- A member that returns a collection never returns `null`.
- A public member checks each reference argument it dereferences with
  `ArgumentNullException.ThrowIfNull` (CA1062): nullable annotations bind only
  callers compiled with them.

## 6. Exceptions only for the exceptional

The owner, 2026-12-09: *.NET exceptions might be expensive, try to avoid
them.* Measured on .NET 11.0.1, Release: a `FormatException` thrown and caught
costs about 18,800 ns, and `int.TryParse` on the same text about 11 ns, some
1,700 times less. Best practices for exceptions (2025-10-22) draws the line: an
exception is for a rare event; a condition that "happens routinely and could
be considered part of normal execution" is checked in code.

An expected outcome is never an exception: text that does not parse, a key
that is absent, input from outside that is invalid (a message, a file, an
operator's entry), a Party that refuses, an empty queue, the end of a stream,
a library that is not there, and a stop requested in a loop. The forms:

- **Try.** `bool TryX(..., [NotNullWhen(true)] out T? result)`, or
  `[NotNullWhen(false)] out string? refusal` set to `null` on success; out
  parameters last. Before GA a throwing twin is not kept beside it unless a
  caller cannot go on.
- **A union when the caller must know why.** `union Reading(Port, Refusal)`,
  read with an exhaustive `switch`.
- **`null` or `Nullable<T>`** for a common miss, with the attribute saying so.
- **The library's Try forms**, never the throwing one inside a `try`:
  `TryParse` on spans, `TryFormat`, `TryGetValue`, `TryAdd`, `TryDequeue`,
  `Uri.TryCreate`, `IPAddress.TryParse`, `Enum.TryParse`, `Utf8.TryWrite`.
- **Never `try { Parse } catch { return false; }`**: that is the throw paid
  and hidden.
- **A property getter never throws.** A section the build may lack is a
  nullable property or a Try method.
- **Cancellation that is the normal end does not throw:** `await
  Task.Delay(Timeout.InfiniteTimeSpan, cancellationToken)
  .ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing)`, then test the
  token. A hot loop tests `IsCancellationRequested` and returns.
- **The C ABI:** a status by which the runtime reports an expected outcome
  becomes a Try result or a union in the wrapper, never an
  `ArgumentException`. An exception is only for a status that means a defect.

An exception remains for a caller's mistake, raised by the throw helpers
(`ArgumentNullException.ThrowIfNull`, `ObjectDisposedException.ThrowIf` and
kin), synchronously, before the asynchronous part; a broken invariant; and a
failure no caller can act on. Catch only where the failure is handled, rethrow
with `throw;`, and catch `Exception` only at a boundary (a native callback, a
cmdlet, a host's loop, a UI's last line), with its reason beside it.

## 7. Asynchronous code

From Asynchronous programming scenarios and the TAP guidance:

- I/O is awaited, never wrapped in `Task.Run`, and an async method calls the
  async twin of what it calls (CA1849).
- Never `.Result`, `.Wait()` or `Thread.Sleep` in code that can await. A
  synchronous wait stands only on a dedicated thread, and says so.
- `async void` only for event handlers. Every started task has an owner that
  keeps, observes and drains it.
- Every asynchronous method that can be stopped takes a `CancellationToken`,
  last, and passes it on; a cmdlet takes `PipelineStopToken`. A
  `CancellationTokenSource` is disposed, and cancelled outside a lock.
- A channel's reader ends when `WaitToReadAsync` answers false.
- Library code awaits with `ConfigureAwait(false)` (CA2007). An application,
  a user interface and a test do not: CA2007 is off for them, and
  `ConfigureAwait(true)` is never written.
- Time comes from an injected `TimeProvider`; a test uses `FakeTimeProvider`.

## 8. Resources

From the dispose pattern and Implement a DisposeAsync method:

- A type that owns a disposable is `IDisposable`, and `IAsyncDisposable` too
  when the resource closes asynchronously. A disposable is disposed by whoever
  owns it, in tests too; where ownership moves, the line says to whom.
- Disposal can be called twice and does nothing the second time; it never
  throws. An unsealed disposable has `protected virtual void Dispose(bool)`.
- A native handle is a `SafeHandle`, never an `IntPtr` with a finalizer.
- `using` declarations, not nested `using` blocks.
- A temporary folder is `Directory.CreateTempSubdirectory`, a test's is
  `TestFolder`'s, never a name built under `Path.GetTempPath`.

## 9. The C ABI

The estate's .NET calls the Rust runtime through one C ABI (the native
interop best practices; P/Invoke source generation):

- `[LibraryImport]` on a `static partial` method, never `[DllImport]` and never
  a function pointer fetched with `NativeLibrary.GetExport` for a call: the
  generator writes and checks the marshalling. The runtime is loaded by its
  path, and one `NativeLibrary.SetDllImportResolver` per assembly maps the
  library's name to that handle; a process loads one runtime library.
- A type the ABI shares has one `[CustomMarshaller]`: `XmipStr` is
  `XmipStrMarshaller`, named with `StringMarshalling.Custom` and
  `StringMarshallingCustomType`. No call packs UTF-8 or pins a buffer by hand.
- Each parameter is the .NET type of the C type: `uint` for `uint32_t`,
  `nuint` for `size_t`, `[MarshalAs(UnmanagedType.U1)] bool` for a C `bool`,
  an enum for a set of values. A function the header types as returning
  `XmipStatus` returns `XmipStatus`, never an `int` and a cast.
- A struct crossing the boundary is blittable and `LayoutKind.Sequential`; a
  fixed buffer is an `[InlineArray]`.
- A handle the runtime gives out is a `SafeHandle` whose `ReleaseHandle` calls
  the runtime's own free function.
- An answer the runtime writes goes into a buffer from the one call helper,
  rented from the pool or on the stack and asked again at its length, never a
  new array per call.
- A callback is a function pointer with `[UnmanagedCallersOnly]`, its whole
  body inside one `try`, never a delegate kept alive by hand.
- A member whose caller needs an unsafe block says `unsafe` and why.

## 10. Secrets

From Securing state data and Generating keys for encryption and decryption:

- A password, key or certificate's private key never becomes a .NET string.
  It crosses as UTF-8 bytes in a pinned buffer, and every buffer that held it
  is wiped with `CryptographicOperations.ZeroMemory`, never `Array.Clear`.
- Code loaded from a path sits in a folder only this user can write.

## 11. Blazor components

- `@key` goes on every list drawn from live data.
- Work a component starts is cancelled on dispose, and its failure reaches
  `DispatchExceptionAsync`.
- A component never writes its own parameters.

## 12. PowerShell cmdlets

- A cmdlet derives from `XmipCommand`, uses ShouldProcess for every change,
  declares `[OutputType]`, and writes an `ErrorRecord` with an ID.
- A multi-value parameter is an array, since PowerShell binds one; every
  other property returns a read-only list.

## 13. Tests

- xUnit v3 on Microsoft.Testing.Platform, which `global.json` names as the
  runner of `dotnet test`: `dotnet test --project X.csproj`.
- A test passes `TestContext.Current.CancellationToken` where it can be
  stopped, and skips with `Assert.SkipUnless`, never an early `return`.
- One act per test, no logic, exact assertions.

## 14. Analysis

- `<AnalysisLevel>latest-all</AnalysisLevel>` and
  `<AnalysisModeStyle>All</AnalysisModeStyle>`, with
  `<EnforceCodeStyleInBuild>true</EnforceCodeStyleInBuild>` and
  `<TreatWarningsAsErrors>true</TreatWarningsAsErrors>`: every CA and IDE rule
  runs, and a rule broken is a build broken, as in Rust. On SDK 11.0.101,
  `preview-all` turns on no CA rule at all, and `latest-all` alone leaves the
  IDE rules at their defaults: both lines are needed.
- Severities live in global analyzer configuration files, never in an
  option's `:severity` suffix: the root `.globalconfig` for every project,
  `application.globalconfig` for an application, a user interface and a test
  (added from `Directory.Build.props`, since an analyzer file a `.targets`
  file adds is dropped), and a project's own file beside it, named by what
  it holds and added by its project file (Xmip.Abi's `interop.globalconfig`:
  CA1815; Xmip.PowerShell's `cmdlet.globalconfig`: CA1819). Only the root's
  is named `.globalconfig`, since the compiler reads a file of that name for
  every project below it. Each line states its reason.
- Source a package compiles into a project is the package's, not Xmip's:
  a target in `Directory.Build.targets` writes `package-source.globalconfig`
  beside the build as the compile starts, which the compiler then takes,
  naming each such file generated code by its full path, and CA5392 by name,
  since the security rules read generated code too (the Windows App SDK's
  initializers in the Desktop app). Xmip's own code keeps every rule.
- A rule answered at one site names its reason there: `#pragma warning
  disable CAxxxx // why`, restored after the line, or `[SuppressMessage(...,
  Justification = "...")]`.

## 15. What this is enforced by

| Rule | Section | Enforced by |
| --- | --- | --- |
| A file over 400 lines, a line over 100 columns, `.cs` and `.razor` | 1 | `test/CSharp.Style.Test.ps1` |
| Layout, file-scoped namespaces, braces, accessibility, `var` | 1, 4 | `dotnet format --verify-no-changes` and the IDE rules at build |
| Field and constant names | 4 | IDE1006 at build, `.globalconfig` naming rules |
| Nullability, argument checks | 5 | the compiler and CA1062 at build |
| Throw helpers, catch-alls, disposal, async twins, ConfigureAwait in libraries | 6, 7, 8 | CA1513, CA1031, CA2000, CA1063, CA1849 and CA2007 at build |
| `[LibraryImport]`, not `[DllImport]` | 9 | SYSLIB1054 at build |
| A temporary path outside `TestFolder` and its listed sites | 8 | `test/CSharp.Style.Test.ps1` |
| A `PackageReference` with a `Version` | 3 | NU1008 at restore (central versions) |
| An array returned by a property, a nested public type | 12, 2 | CA1819 and CA1034 at build |

## 16. What this does not enforce

It leaves these to review: whether a file has one subject; whether a name uses
the estate's words; whether an outcome is expected or exceptional; when a
synchronous wait is justified; Spans first and no LINQ on a hot path; secrets
as bytes; `@key` on live lists; a component's logic outside `@code`; class or
struct; whether a `ValueTask` is measured.
