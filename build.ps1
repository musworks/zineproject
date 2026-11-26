<#
.SYNOPSIS
    Build script for Musnotes Experimental Zine.
.DESCRIPTION
    Compiles Markdown manuscripts into B6 ISO (125 x 176 mm) print-ready PDF
    (via Pandoc + XeLaTeX) and/or Word DOCX for editorial review.
.PARAMETER Manuscript
    Path to the Markdown manuscript file. Default: manuscripts/test_divider.md
.PARAMETER Format
    Output format: 'pdf', 'docx', or 'all'. Default: 'all'
.EXAMPLE
    .\build.ps1
    .\build.ps1 -Manuscript manuscripts/test_divider.md -Format pdf
#>

param(
    [string]$Manuscript = "manuscripts/test_divider.md",
    [ValidateSet("pdf", "docx", "all")]
    [string]$Format = "all"
)

# Ensure Environment PATH includes Pandoc, MiKTeX, and Chocolatey
$env:Path = "C:\Users\justf\AppData\Local\Programs\Zettlr\resources;C:\Program Files\MiKTeX\miktex\bin\x64;" + [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User") + ";C:\ProgramData\chocolatey\bin"

# Project paths
$ProjectRoot = $PSScriptRoot
$OutputDir = Join-Path $ProjectRoot "output"
$TemplatePath = Join-Path $ProjectRoot "templates\zine.tex"
$FilterPath = Join-Path $ProjectRoot "filters\mus-divider.lua"
$LayoutFilterPath = Join-Path $ProjectRoot "filters\zine-layouts.lua"
$SvgSource = Join-Path $ProjectRoot "assets\mus-symbol.svg"
$PdfSymbol = Join-Path $ProjectRoot "assets\mus-symbol.pdf"

# 1. Ensure output directory exists
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
}

# 2. Ensure vector symbol PDF exists; generate once if missing
if (-not (Test-Path $PdfSymbol)) {
    Write-Host "[assets] Generating $PdfSymbol from SVG..." -ForegroundColor Cyan
    rsvg-convert -f pdf -o $PdfSymbol $SvgSource
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to generate $PdfSymbol"
        exit 1
    }
}

# Validate manuscript
if (-not (Test-Path $Manuscript)) {
    Write-Error "Manuscript file not found: $Manuscript"
    exit 1
}

$BaseName = [System.IO.Path]::GetFileNameWithoutExtension($Manuscript)

# 3. Build PDF via XeLaTeX + Lua filter
if ($Format -eq "pdf" -or $Format -eq "all") {
    $PdfOutput = Join-Path $OutputDir "$BaseName.pdf"
    Write-Host "[pdf] Compiling $Manuscript -> $PdfOutput..." -ForegroundColor Green
    pandoc $Manuscript `
        -o $PdfOutput `
        --template=$TemplatePath `
        --lua-filter=$LayoutFilterPath `
        --lua-filter=$FilterPath `
        --pdf-engine=xelatex

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[pdf] Success: $PdfOutput" -ForegroundColor Green
    } else {
        Write-Error "PDF compilation failed with exit code $LASTEXITCODE"
    }
}

# 4. Build DOCX for editorial review
if ($Format -eq "docx" -or $Format -eq "all") {
    $DocxOutput = Join-Path $OutputDir "$BaseName.docx"
    Write-Host "[docx] Compiling $Manuscript -> $DocxOutput..." -ForegroundColor Blue
    pandoc $Manuscript `
        -o $DocxOutput `
        --lua-filter=$LayoutFilterPath `
        --lua-filter=$FilterPath

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[docx] Success: $DocxOutput" -ForegroundColor Blue
    } else {
        Write-Error "DOCX compilation failed with exit code $LASTEXITCODE"
    }
}
