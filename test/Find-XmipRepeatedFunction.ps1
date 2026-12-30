#requires -PSEdition Core

<#
.SYNOPSIS
    The functions the estate ships written more than once, whatever their
    names: what test/Duplication.Test.ps1 refuses.

.DESCRIPTION
    Every function of the Rust and PowerShell files git tracks is read, its
    comments left out, and its body compared with every other's. A name the
    function gives itself, an argument or a variable, is compared by its
    place, so a copy whose names were changed is found; what it calls, the
    members it names and its texts are compared as they are written, since
    two functions that call different things do different things. Find-
    XmipDuplication compares lines, and sees no copy with other names.

    A function counts from -Token tokens, a word or a sign each. Shorter ones
    are mostly an interface's own shape, one call handed on, which a shared
    function would only write again. Tests are left out: what stands under
    test, benches or examples, and what follows a file's first cfg(test).

    The tokens are C#'s to read, compiled once here: PowerShell took minutes
    over the estate's thirty thousand functions, and this takes seconds.

        . ./test/Find-XmipRepeatedFunction.ps1
        Find-XmipRepeatedFunction -Root .

    Style: doc/governance/powershell-style.md
#>

if (-not ('XmipFunctionReader' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;

public sealed record XmipFunction(string File, int Line, string Name, int Tokens, string Body);

public static class XmipFunctionReader
{
    private const string Words =
        "as async await break const continue crate dyn else enum fn for if impl in let loop match "
        + "mod move mut pub ref return self Self static struct super trait type unsafe use where "
        + "while Some None Ok Err true false String str u8 u16 u32 u64 usize i32 i64 bool Vec "
        + "Option Result foreach param function";

    private static readonly HashSet<string> Kept = new(Words.Split(' '));

    private static readonly Regex Token = new(
        @"//[^\n]*|/\*[\s\S]*?\*/|<#[\s\S]*?#>|r(#*)""[\s\S]*?""\1|""(?:[^""\\]|\\[\s\S])*""" +
        @"|'(?:[^'\\\n]|\\.[^']*)'|\$\w+|[A-Za-z_]\w*(?:-[A-Za-z]\w*)*|[0-9][\w.]*|\s+|.",
        RegexOptions.Compiled);

    private static readonly Regex Tests = new(
        @"(^|/)(tests?|benches|examples)(/|\.)|\.Test\.", RegexOptions.Compiled);

    public static XmipFunction[] Read(string root, string[] files, int least)
    {
        var found = new ConcurrentBag<XmipFunction>();
        Parallel.ForEach(files.Where(file => !Tests.IsMatch(file)), file =>
        {
            foreach (var one in Within(root, file, least)) { found.Add(one); }
        });
        return found.ToArray();
    }

    private static List<(string Text, int Line)> Split(string text, bool rust)
    {
        var tokens = new List<(string, int)>();
        int line = 1;
        bool comment = false;
        foreach (Match match in Token.Matches(text))
        {
            string one = match.Value;
            int at = line;
            line += one.Count(character => character == '\n');
            if (string.IsNullOrWhiteSpace(one))
            {
                comment &= at == line;
                continue;
            }
            comment |= !rust && one == "#";
            if (comment || one.StartsWith("//") || one.StartsWith("/*") || one.StartsWith("<#"))
            {
                continue;
            }
            tokens.Add((one, at));
        }
        return tokens;
    }

    private static IEnumerable<XmipFunction> Within(string root, string file, int least)
    {
        bool rust = file.EndsWith(".rs");
        var tokens = Split(System.IO.File.ReadAllText(Path.Combine(root, file)), rust);
        for (int at = 0; at + 2 < tokens.Count; at++)
        {
            if (rust && tokens[at].Text == "cfg" && Tested(tokens, at + 2)) { yield break; }
            string name = tokens[at + 1].Text;
            if (tokens[at].Text != (rust ? "fn" : "function") || !char.IsLetter(name[0]))
            {
                continue;
            }
            int open = Opening(tokens, at + 2);
            int close = open < 0 ? -1 : Closing(tokens, open);
            if (close - open + 1 < least || close < 0) { continue; }
            yield return new XmipFunction(
                file, tokens[at].Line, name, close - open + 1, Body(tokens, open, close));
        }
    }

    // cfg(test), and cfg(all(test, ...)).
    private static bool Tested(List<(string Text, int Line)> tokens, int at) =>
        tokens[at].Text == "test"
        || (tokens[at].Text == "all" && at + 2 < tokens.Count && tokens[at + 2].Text == "test");

    private static int Opening(List<(string Text, int Line)> tokens, int at)
    {
        for (int depth = 0; at < tokens.Count; at++)
        {
            string one = tokens[at].Text;
            if (one is "(" or "[") { depth++; }
            if (one is ")" or "]") { depth--; }
            if (depth == 0 && one == ";") { return -1; }
            if (depth == 0 && one == "{") { return at; }
        }
        return -1;
    }

    private static int Closing(List<(string Text, int Line)> tokens, int at)
    {
        for (int depth = 0; at < tokens.Count; at++)
        {
            if (tokens[at].Text == "{") { depth++; }
            if (tokens[at].Text == "}" && --depth == 0) { return at; }
        }
        return -1;
    }

    private static string Body(List<(string Text, int Line)> tokens, int open, int close)
    {
        var places = new Dictionary<string, int>();
        var body = new StringBuilder();
        for (int at = open; at <= close; at++)
        {
            string one = tokens[at].Text;
            string next = at < close ? tokens[at + 1].Text : "";
            bool path = next == ":" && at + 2 <= close && tokens[at + 2].Text == ":";
            bool field = tokens[at - 1].Text == ".";
            bool named = field || next is "(" or "!" || path || one.Contains('-');
            if (Kept.Contains(one) || named || !(char.IsLetter(one[0]) || one[0] is '_' or '$'))
            {
                body.Append(one);
            }
            else
            {
                if (!places.TryGetValue(one, out int place))
                {
                    places[one] = place = places.Count;
                }
                body.Append('\u00a7').Append(place);
            }
            body.Append(' ');
        }
        return body.ToString();
    }
}
'@
}

function Find-XmipRepeatedFunction {
    <#
        .SYNOPSIS
        Each group of functions with one body, the largest first: the tokens
        of the body and where it stands.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter()]
        [int] $Token = 40
    )

    [string] $folder = (Resolve-Path -LiteralPath $Root).ProviderPath
    [string[]] $tracked = @(
        git -C $folder -c core.quotePath=off ls-files --recurse-submodules -- '*.rs' '*.ps1' |
            Where-Object { Test-Path -LiteralPath (Join-Path -Path $folder -ChildPath $_) })
    [object[]] $read = [XmipFunctionReader]::Read($folder, $tracked, $Token)
    $read | Group-Object -Property Body | Where-Object -Property Count -GT 1 | ForEach-Object {
        [pscustomobject]@{
            Tokens = $_.Group[0].Tokens
            Places = [string[]] @($_.Group |
                    Sort-Object -Property File, Line |
                    ForEach-Object { '{0} {1}:{2}' -f $_.Name, $_.File, $_.Line })
            }
        } | Sort-Object -Property Tokens -Descending
}
