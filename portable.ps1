param([string]$Destination = (Join-Path $PSScriptRoot 'dist'))
$ErrorActionPreference = 'Stop'
# Explicit allowlist prevents including settings, clips and local build files.
$exe = Join-Path $PSScriptRoot 'target\release\QUANT.exe'
$version = (Get-Item -LiteralPath $exe).VersionInfo.ProductVersion
if (!$version) { throw 'Build a release first.' }
$runtime = Get-ChildItem "$env:ProgramFiles\Microsoft Visual Studio\*\*\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" -Directory -ErrorAction SilentlyContinue |
    Sort-Object -Descending -Property FullName | Select-Object -First 1 -ExpandProperty FullName
if (!$runtime) {throw 'MSVC x64 redistributable DLLs not found.'}
$tools = @('avcodec-63.dll','avdevice-63.dll','avfilter-12.dll','avformat-63.dll','avutil-61.dll',
    'FFmpeg-LICENSE.txt','ffmpeg.exe','ffprobe.exe','node.exe','node-LICENSE.txt','nnnoiseless-LICENSE.txt','yt-dlp-LICENSE.txt','onnxruntime-LICENSE.txt',
    'onnxruntime.dll','swresample-7.dll','swscale-10.dll','u2netp.onnx','yt-dlp.exe')
$files = [ordered]@{'QUANT.exe'=$exe; 'LICENSE.txt'=(Join-Path $PSScriptRoot 'LICENSE'); 'THIRD_PARTY.md'=(Join-Path $PSScriptRoot 'THIRD_PARTY.md'); 'README.md'=(Join-Path $PSScriptRoot 'README.md');'START.txt'=(Join-Path $PSScriptRoot 'START.txt')}
foreach ($name in @('mcp.cjs','en.json')) {$files["tools/$name"]=Join-Path $PSScriptRoot "ui\$name"}
foreach ($name in $tools) {$files["tools/$name"]=Join-Path $PSScriptRoot "tools\$name"}
foreach ($name in @('msvcp140.dll','msvcp140_1.dll','vcruntime140.dll','vcruntime140_1.dll')) {$files[$name]=Join-Path $runtime $name}
foreach ($source in $files.Values) {
    if (!(Test-Path -LiteralPath $source -PathType Leaf)) {throw "Missing file $source"}
}
$folder = New-Item -Path $Destination -ItemType Directory -Force
$zip = Join-Path $folder.FullName "QUANT-$version-Windows-x64.zip"
if(Test-Path -LiteralPath $zip){throw "File already exists $zip"}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::Open($zip,[System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($pair in $files.GetEnumerator()){
        [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$pair.Value,"QUANT/$($pair.Key)",[System.IO.Compression.CompressionLevel]::Optimal)
    }
} finally {$archive.Dispose()}
Get-Item -LiteralPath $zip | Select-Object FullName, Length
