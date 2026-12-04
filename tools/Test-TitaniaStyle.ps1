<#
.SYNOPSIS
    The Titania style check (design-specs/style.md section 10).
.DESCRIPTION
    Scans C++ sources and Qt Designer forms under each path for code that bypasses the shared look.
    Suppress a finding with a trailing "// titania-style: allow TITnnn <reason>" on the same line.
    Exits 0 when clean and 1 with a list of findings otherwise.
#>
param(
    [Parameter(Mandatory, ValueFromRemainingArguments)]
    [string[]] $Path
)

$ErrorActionPreference = 'Stop'

$namedColors = 'white|black|red|darkRed|green|darkGreen|blue|darkBlue|cyan|darkCyan|magenta|darkMagenta|yellow|darkYellow|gray|darkGray|lightGray'
$codeRules = @(
    @{ Id = 'TIT001'; Pattern = '\bsetPalette\s*\('; Message = 'setPalette: the palette belongs to titania-ui.' }
    @{ Id = 'TIT002'; Pattern = '\bsetStyle\s*\(|\bQStyleFactory\b'; Message = 'Widget style override: the style belongs to titania-ui.' }
    @{ Id = 'TIT003'; Pattern = '\bQColor(\s+\w+)?\s*[({]\s*(\d|u?"|QStringLiteral|QLatin1String)|\bQColor::from(Rgb\w*|Hsl\w*|Hsv\w*|String)\s*\(\s*(0x|\d|u?"|QStringLiteral)|"#([0-9A-Fa-f]{3,4}|[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})"|\bQt::(' + $namedColors + ')\b'; Message = 'Color literal: use the palette or a titania-ui color.' }
    @{ Id = 'TIT004'; Pattern = '\bsetStyleSheet\s*\('; Message = 'setStyleSheet: styling belongs to titania-ui.' }
    @{ Id = 'TIT005'; Pattern = '\bQMessageBox::(Yes|No)\b'; Message = 'Yes/No buttons: name the action and use Cancel.' }
)
$formRules = @(
    @{ Id = 'TIT001'; Pattern = '<palette>'; Message = 'Form palette: the palette belongs to titania-ui.' }
    @{ Id = 'TIT004'; Pattern = 'name="styleSheet"'; Message = 'Form style sheet: styling belongs to titania-ui.' }
)

$findings = [System.Collections.Generic.List[object]]::new()
$files = foreach ($root in $Path) {
    if (Test-Path -LiteralPath $root -PathType Leaf) { Get-Item -LiteralPath $root }
    elseif (Test-Path -LiteralPath $root -PathType Container) {
        Get-ChildItem -LiteralPath $root -Recurse -File -Include *.cpp, *.cxx, *.cc, *.hpp, *.h, *.hxx, *.ui
    } else { throw "Path not found: $root" }
}

foreach ($file in $files) {
    $rules = if ($file.Extension -eq '.ui') { $formRules } else { $codeRules }
    $lineNumber = 0
    foreach ($line in [System.IO.File]::ReadLines($file.FullName)) {
        $lineNumber++
        $allowed = [regex]::Matches($line, 'titania-style:\s*allow\s+(TIT\d{3})') | ForEach-Object { $_.Groups[1].Value }
        # Ignore line comments so that prose about a call is not a finding.
        $code = if ($file.Extension -eq '.ui') { $line } else { $line -replace '//.*$', '' }
        foreach ($rule in $rules) {
            if ($allowed -contains $rule.Id) { continue }
            if ($code -match $rule.Pattern) {
                $findings.Add([pscustomobject]@{ Rule = $rule.Id; File = $file.FullName; Line = $lineNumber; Message = $rule.Message })
            }
        }
    }
}

if ($findings.Count -eq 0) {
    Write-Output "No style findings in $(@($files).Count) files."
    exit 0
}
foreach ($finding in $findings | Sort-Object Rule, File, Line) {
    Write-Output ('{0}({1}): {2} {3}' -f $finding.File, $finding.Line, $finding.Rule, $finding.Message)
}
Write-Output "$($findings.Count) style findings. See design-specs/style.md section 10."
exit 1
