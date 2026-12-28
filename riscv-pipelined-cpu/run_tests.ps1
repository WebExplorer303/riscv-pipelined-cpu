# runs every test suite on Windows (PowerShell), same as "make test"
# usage:  .\run_tests.ps1
# needs Icarus Verilog (iverilog and vvp) on the PATH

$ErrorActionPreference = "Stop"

New-Item -ItemType Directory -Force -Path build | Out-Null

$core = @("rtl/pc.v", "rtl/imem.v", "rtl/control.v", "rtl/imm_gen.v",
          "rtl/regfile.v", "rtl/alu.v", "rtl/dmem.v")

$failed = @()

function Run-Test($name, $sources) {
    Write-Host "=== $name ==="
    & iverilog -g2012 -o "build/$name.out" @sources
    if ($LASTEXITCODE -ne 0) { $script:failed += $name; return }
    $out = & vvp "build/$name.out"
    $out | Write-Host
    if (-not ($out -match "ALL TESTS PASSED")) { $script:failed += $name }
}

foreach ($m in @("alu", "control", "imm_gen", "regfile", "dmem", "pc", "imem")) {
    Run-Test $m @("rtl/$m.v", "tb/${m}_tb.v")
}
Run-Test "cpu_single" (@("rtl/cpu_single.v") + $core + @("tb/cpu_single_tb.v"))
Run-Test "cpu_pipe"   (@("rtl/cpu_pipe.v")   + $core + @("tb/cpu_pipe_tb.v"))

Write-Host ""
if ($failed.Count -eq 0) {
    Write-Host "all test suites passed"
} else {
    Write-Host ("FAILED: " + ($failed -join ", "))
    exit 1
}
