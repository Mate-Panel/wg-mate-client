$ErrorActionPreference = 'Stop'
$out = Join-Path $PSScriptRoot 'check'
New-Item -ItemType Directory -Force $out | Out-Null
$msi = (Get-ChildItem "$PSScriptRoot\build\Matelink-*-windows-x64.msi" | Select-Object -First 1).FullName
$dir = "$env:ProgramFiles\Matelink"

$install = Start-Process msiexec -ArgumentList "/i `"$msi`" /qn /l*v `"$out\install.log`"" -Wait -PassThru
if ($install.ExitCode -ne 0) { throw "install failed: $($install.ExitCode)" }

Get-ChildItem $dir -Recurse -File | Sort-Object Length -Descending | Select-Object Length, FullName | Out-File "$out\files.txt" -Width 300
(Get-ItemProperty 'HKLM:\SOFTWARE\Classes\matelink\shell\open\command').'(default)'
(Get-Service 'Matelink-service').WaitForStatus('Running', '00:00:30')

$app = Start-Process "$dir\Matelink.exe" -PassThru
Start-Sleep 20
if ($app.HasExited) { throw "app exited with code $($app.ExitCode)" }

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$area = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$picture = New-Object System.Drawing.Bitmap $area.Width, $area.Height
[System.Drawing.Graphics]::FromImage($picture).CopyFromScreen(0, 0, 0, 0, $area.Size)
$picture.Save("$out\start.png")

Start-Process 'matelink://add?url=https%3A%2F%2Fpanel.example.com%2Fsub%2Fabcdefgh12345678'
Start-Sleep 5
[System.Drawing.Graphics]::FromImage($picture).CopyFromScreen(0, 0, 0, 0, $area.Size)
$picture.Save("$out\link.png")

$remove = Start-Process msiexec -ArgumentList "/x `"$msi`" /qn /l*v `"$out\uninstall.log`"" -Wait -PassThru
if ($remove.ExitCode -ne 0) { throw "uninstall failed: $($remove.ExitCode)" }
if (Get-Service 'Matelink-service' -ErrorAction SilentlyContinue) { throw 'service is still registered' }
if (Test-Path "$dir\Matelink.exe") { throw 'program files are still there' }
