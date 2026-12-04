<#
.SYNOPSIS
    Creates a Titania application repository from the template.
.DESCRIPTION
    Derives the executable, CLI, namespace and identity names from -Name, copies template/ with
    those names filled in, generates a monogram icon, pins the latest titania-ui tag, and makes the
    first commit on main. The AppId GUID and AppUserModelID it generates are permanent.
.EXAMPLE
    D:\titania\titania-ui\tools\New-TitaniaApp.ps1 -Name 'Example Tool'
    Creates D:\titania\example-tool with ExampleTool.exe, example-tool-cli.exe and Titania.ExampleTool.
#>
param(
    [Parameter(Mandatory)] [ValidatePattern('^[A-Za-z][A-Za-z0-9 \-]*$')] [string] $Name,
    [string] $Destination,
    [string] $Author = 'Ian Rastall',
    [switch] $NoCommit
)

$ErrorActionPreference = 'Stop'
$uiRoot = Split-Path -Parent $PSScriptRoot
$template = Join-Path $uiRoot 'template'

$words = @($Name -split '[^A-Za-z0-9]+' | Where-Object { $_ })
$exe = ($words | ForEach-Object { $_.Substring(0, 1).ToUpperInvariant() + $_.Substring(1) }) -join ''
$slug = ($words | ForEach-Object { $_.ToLowerInvariant() }) -join '-'
$namespace = ($words | ForEach-Object { $_.ToLowerInvariant() }) -join ''
if ($namespace -notmatch '^[a-z][a-z0-9]*$') { throw "Cannot derive a C++ namespace from '$Name'." }

$tag = git -C $uiRoot describe --tags --abbrev=0 --match 'v*' 2>$null
if ($LASTEXITCODE -ne 0 -or !$tag) { throw 'titania-ui has no release tag (v*). Tag a commit first.' }
if (!$Destination) { $Destination = Join-Path (Split-Path -Parent $uiRoot) $slug }
if ((Test-Path -LiteralPath $Destination) -and (Get-ChildItem -Force -LiteralPath $Destination | Select-Object -First 1)) {
    throw "$Destination already exists and is not empty."
}

$tokens = [ordered]@{
    '__APP_NAME__'       = $Name
    '__APP_SLUG__'       = $slug
    '__APP_EXE__'        = $exe
    '__APP_NS__'         = $namespace
    '__APP_MACRO__'      = $namespace.ToUpperInvariant()
    '__APP_ID__'         = "Titania.$exe"
    '__APP_GUID__'       = [guid]::NewGuid().ToString().ToUpperInvariant()
    '__YEAR__'           = (Get-Date).Year.ToString()
    '__AUTHOR__'         = $Author
    '__TITANIA_UI_TAG__' = $tag
    '__DATE__'           = (Get-Date).ToString('d MMMM yyyy', [Globalization.CultureInfo]::InvariantCulture)
}
function Expand-Tokens([string] $Text) {
    foreach ($token in $tokens.GetEnumerator()) { $Text = $Text.Replace($token.Key, $token.Value) }
    return $Text
}

# A rounded square in the default accent with the app's initial: 16 to 48 as DIBs, 256 as PNG.
function New-MonogramIcon([string] $Path, [string] $Letter) {
    Add-Type -AssemblyName System.Drawing
    $images = foreach ($size in 16, 20, 24, 32, 40, 48, 64, 256) {
        $bitmap = [System.Drawing.Bitmap]::new($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
        $graphics.SmoothingMode = 'AntiAlias'
        $graphics.Clear([System.Drawing.Color]::Transparent)
        $radius = [Math]::Max(2.0, $size * 0.22)
        $shape = [System.Drawing.Drawing2D.GraphicsPath]::new()
        $edge = $size - 1
        $shape.AddArc(0, 0, 2 * $radius, 2 * $radius, 180, 90)
        $shape.AddArc($edge - 2 * $radius, 0, 2 * $radius, 2 * $radius, 270, 90)
        $shape.AddArc($edge - 2 * $radius, $edge - 2 * $radius, 2 * $radius, 2 * $radius, 0, 90)
        $shape.AddArc(0, $edge - 2 * $radius, 2 * $radius, 2 * $radius, 90, 90)
        $shape.CloseFigure()
        $graphics.FillPath([System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(0x32, 0x65, 0x60)), $shape)
        $glyph = [System.Drawing.Drawing2D.GraphicsPath]::new()
        $family = [System.Drawing.FontFamily]::new('Segoe UI Semibold')
        $glyph.AddString($Letter, $family, 0, $size * 0.7, [System.Drawing.PointF]::new(0, 0), [System.Drawing.StringFormat]::GenericTypographic)
        $bounds = $glyph.GetBounds()
        $matrix = [System.Drawing.Drawing2D.Matrix]::new()
        $matrix.Translate(($size - $bounds.Width) / 2 - $bounds.X, ($size - $bounds.Height) / 2 - $bounds.Y)
        $glyph.Transform($matrix)
        $graphics.FillPath([System.Drawing.Brushes]::White, $glyph)
        $graphics.Dispose()

        $stream = [IO.MemoryStream]::new()
        $writer = [IO.BinaryWriter]::new($stream)
        if ($size -eq 256) {
            $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
        } else {
            $maskStride = [int][Math]::Floor(($size + 31) / 32) * 4
            $writer.Write([int]40); $writer.Write([int]$size); $writer.Write([int]($size * 2))
            $writer.Write([int16]1); $writer.Write([int16]32); $writer.Write([int]0)
            $writer.Write([int]($size * $size * 4 + $maskStride * $size))
            $writer.Write([int]0); $writer.Write([int]0); $writer.Write([int]0); $writer.Write([int]0)
            $rect = [System.Drawing.Rectangle]::new(0, 0, $size, $size)
            $data = $bitmap.LockBits($rect, 'ReadOnly', [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
            $row = [byte[]]::new($size * 4)
            for ($y = $size - 1; $y -ge 0; $y--) {
                [Runtime.InteropServices.Marshal]::Copy([IntPtr]::Add($data.Scan0, $y * $data.Stride), $row, 0, $row.Length)
                $writer.Write($row)
            }
            $bitmap.UnlockBits($data)
            $writer.Write([byte[]]::new($maskStride * $size))
        }
        $writer.Flush()
        $bitmap.Dispose()
        [pscustomobject]@{ Size = $size; Bytes = $stream.ToArray() }
    }

    $file = [IO.File]::Create($Path)
    $writer = [IO.BinaryWriter]::new($file)
    $writer.Write([int16]0); $writer.Write([int16]1); $writer.Write([int16]$images.Count)
    $offset = 6 + 16 * $images.Count
    foreach ($image in $images) {
        $dimension = if ($image.Size -ge 256) { 0 } else { $image.Size }
        $writer.Write([byte]$dimension); $writer.Write([byte]$dimension); $writer.Write([byte]0); $writer.Write([byte]0)
        $writer.Write([int16]1); $writer.Write([int16]32); $writer.Write([int]$image.Bytes.Length); $writer.Write([int]$offset)
        $offset += $image.Bytes.Length
    }
    foreach ($image in $images) { $writer.Write($image.Bytes) }
    $writer.Dispose()
}

New-Item -ItemType Directory -Force -Path $Destination | Out-Null
$Destination = (Resolve-Path -LiteralPath $Destination).Path
$utf8 = [Text.UTF8Encoding]::new($false)
foreach ($file in Get-ChildItem -LiteralPath $template -Recurse -File -Force) {
    $relative = [IO.Path]::GetRelativePath($template, $file.FullName)
    $target = Join-Path $Destination (Expand-Tokens $relative)
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
    [IO.File]::WriteAllText($target, (Expand-Tokens ([IO.File]::ReadAllText($file.FullName, $utf8))), $utf8)
}
$leftover = Get-ChildItem -LiteralPath $Destination -Recurse -File | Select-String -Pattern '__(APP_[A-Z]+|YEAR|AUTHOR|TITANIA_UI_TAG|DATE)__' | Select-Object -First 1
if ($leftover) { throw "Unexpanded template token: $($leftover.Path):$($leftover.LineNumber)" }

$resources = New-Item -ItemType Directory -Force -Path (Join-Path $Destination 'app\resources')
New-MonogramIcon (Join-Path $resources.FullName 'app.ico') $exe.Substring(0, 1)

if (!$NoCommit) {
    git -C $Destination init --quiet --initial-branch=main
    git -C $Destination add --all
    git -C $Destination commit --quiet -m "Create $Name from the Titania template (titania-ui $tag)"
    if ($LASTEXITCODE -ne 0) { throw 'The first commit failed.' }
}

[pscustomobject]@{
    Name           = $Name
    Path           = $Destination
    Executable     = "$exe.exe"
    Cli            = "$slug-cli.exe"
    AppUserModelId = $tokens['__APP_ID__']
    AppId          = $tokens['__APP_GUID__']
    TitaniaUi      = $tag
}
