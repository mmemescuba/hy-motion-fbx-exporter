param([string]$Character, [switch]$Install, [switch]$Generate)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root
$run = Join-Path $root ("lab-runs\" + [guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $run -Force | Out-Null
Start-Transcript -Path (Join-Path $run 'run.log')
function Invoke-Checked($exe, [string[]]$argv) {
    & $exe @argv
    if ($LASTEXITCODE -ne 0) { throw "Command failed: $exe ($LASTEXITCODE)" }
}
try {
    Invoke-Checked 'git' @('rev-parse','HEAD')
    Invoke-Checked 'nvidia-smi' @('--query-gpu=name,memory.total,memory.free,driver_version','--format=csv')
    $os = Get-CimInstance Win32_OperatingSystem
    Write-Host ("RAM total/free GiB: {0:N1}/{1:N1}" -f ($os.TotalVisibleMemorySize/1MB),($os.FreePhysicalMemory/1MB))
    $disk = Get-Item $root
    Write-Host ("Repository drive free GiB: {0:N1}" -f ($disk.PSDrive.Free/1GB))
    $venv = Join-Path $root '.venv-earth-lab'
    $py = Join-Path $venv 'Scripts\python.exe'
    if ($Install) {
        if (-not (Test-Path $py)) { Invoke-Checked 'py' @('-3.11','-m','venv',$venv) }
        Invoke-Checked $py @('-m','pip','install','torch==2.6.0','--index-url','https://download.pytorch.org/whl/cu124')
        Invoke-Checked $py @('-m','pip','install','-e','.','transformers>=4.51,<5')
        Invoke-Checked $py @('-m','pip','install','fbxsdkpy','--index-url','https://gitlab.inria.fr/api/v4/projects/18692/packages/pypi/simple')
    }
    if (-not (Test-Path $py)) { Write-Host 'Preflight only. Use -Install to create isolated environment.'; return }
    Invoke-Checked $py @('-m','pip','check')
    Invoke-Checked $py @('-c','import torch, fbx, transformers, psutil; assert torch.cuda.is_available(); print(torch.__version__, transformers.__version__, torch.cuda.mem_get_info(), psutil.virtual_memory())')
    Invoke-Checked $py @('-m','hy_motion_exporter.cli','--help')
    Invoke-Checked $py @('-m','pip','freeze')
    if (-not $Generate) { return }
    if (-not $Character -or -not (Test-Path -LiteralPath $Character -PathType Leaf)) { throw 'Provide a Mixamo FBX with -Character.' }
    # Current CPU encoder is FP32: 8B parameters alone need ~30 GiB.
    # Do not attempt generation on a 16 GiB machine.
    $os = Get-CimInstance Win32_OperatingSystem
    if ($os.FreePhysicalMemory -lt 40MB) { throw 'Blocked: CPU FP32 encoder needs substantially more RAM. Require 40 GiB free for this experimental route.' }
    $env:HF_HUB_DISABLE_IMPLICIT_TOKEN = '1'
    $out = Join-Path $run 'smoke.fbx'
    Invoke-Checked $py @('-m','hy_motion_exporter.cli','A standing person raises the right hand and lowers it.','-c',(Resolve-Path -LiteralPath $Character).Path,'-o',$out,'--model','lite','--precision','none','--cpu-offload','-d','2','-s','42')
    Invoke-Checked $py @((Join-Path $PSScriptRoot 'check_fbx.py'),$out)
} finally { Stop-Transcript }
