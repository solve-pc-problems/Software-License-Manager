# Software License Manager 1.0.0
# Read-only diagnostics; activation is performed through official vendor interfaces.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

function Get-LicenseReport {
    $lines = New-Object 'System.Collections.Generic.List[string]'
    $lines.Add('SOFTWARE LICENSE MANAGER 1.0.0')
    $lines.Add(('Scan: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')))
    $lines.Add('WINDOWS')
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $lines.Add(('OS: ' + $os.Caption + ' | Build: ' + $os.BuildNumber))
        $products = @(Get-CimInstance SoftwareLicensingProduct -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f'" | Where-Object { $_.PartialProductKey })
        $states = @('Unlicensed','Licensed','Initial grace','Additional grace','Non-genuine grace','Notification','Extended grace')
        if (!$products.Count) { $lines.Add('No matching Windows license record. Check Activation settings.') }
        foreach ($p in $products) {
            $n = [int]$p.LicenseStatus
            $status = if ($n -ge 0 -and $n -lt $states.Count) { $states[$n] } else { 'Unknown' }
            $lines.Add(('{0}: {1}' -f $p.Name,$status))
            if ($p.GracePeriodRemaining -gt 0) { $lines.Add(('Reported grace minutes: ' + $p.GracePeriodRemaining)) }
        }
        $lines.Add('Local status is not independent proof of legal entitlement.')
    } catch { $lines.Add('Windows status unavailable. Open official Activation settings.') }
    $lines.Add('')
    $lines.Add('INSTALLED SOFTWARE INVENTORY')
    $paths = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*')
    $apps = @(Get-ItemProperty -Path $paths -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName } | Select-Object DisplayName,DisplayVersion -Unique)
    $patterns = [ordered]@{'Microsoft Office / 365'='Microsoft (365|Office)|Office LTSC';'SketchUp'='SketchUp';'AutoCAD'='AutoCAD'}
    foreach ($entry in $patterns.GetEnumerator()) {
        $lines.Add('')
        $lines.Add($entry.Key)
        $found = @($apps | Where-Object { $_.DisplayName -match $entry.Value })
        if ($found.Count) {
            foreach ($app in $found) { $lines.Add(('{0} {1}' -f $app.DisplayName,$app.DisplayVersion)) }
        } else { $lines.Add('Not detected in standard uninstall registry; installation may still exist.') }
        $lines.Add('Entitlement and expiry: check official account or in-app license page.')
    }
    $lines.Add('')
    $lines.Add('LICENSING SERVICES (read-only)')
    foreach ($name in @('sppsvc','ClickToRunSvc','AdskLicensingService')) {
        $service = Get-Service -Name $name -ErrorAction SilentlyContinue
        if ($service) { $lines.Add(('{0}: {1}' -f $name,$service.Status)) } else { $lines.Add(('{0}: not detected' -f $name)) }
    }
    $lines.Add('Service status alone does not establish a license fault.')
    return ($lines -join [Environment]::NewLine)
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Software License Manager | 1.0.0'
$form.Size = New-Object System.Drawing.Size(920,680)
$form.MinimumSize = New-Object System.Drawing.Size(770,560)
$form.StartPosition = 'CenterScreen'
$form.BackColor = [System.Drawing.Color]::FromArgb(24,29,38)
$form.ForeColor = [System.Drawing.Color]::White
$form.Font = New-Object System.Drawing.Font('Segoe UI',10)
$layout = New-Object System.Windows.Forms.TableLayoutPanel
$layout.Dock = 'Fill'
$layout.Padding = New-Object System.Windows.Forms.Padding(16)
$layout.ColumnCount = 1
$layout.RowCount = 4
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,60)))
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,120)))
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent,100)))
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,45)))
$form.Controls.Add($layout)
$heading = New-Object System.Windows.Forms.Label
$heading.Text = 'SOFTWARE LICENSE MANAGER | Genuine licenses'
$heading.Dock = 'Fill'
$heading.Font = New-Object System.Drawing.Font('Segoe UI',15,[System.Drawing.FontStyle]::Bold)
$layout.Controls.Add($heading,0,0)
$buttons = New-Object System.Windows.Forms.FlowLayoutPanel
$buttons.Dock = 'Fill'
$buttons.AutoScroll = $true
$layout.Controls.Add($buttons,0,1)
$output = New-Object System.Windows.Forms.TextBox
$output.Multiline = $true
$output.ReadOnly = $true
$output.ScrollBars = 'Both'
$output.WordWrap = $false
$output.Dock = 'Fill'
$output.BackColor = [System.Drawing.Color]::FromArgb(38,46,59)
$output.ForeColor = [System.Drawing.Color]::White
$output.Font = New-Object System.Drawing.Font('Consolas',10)
$output.Text = 'Click Scan PC to check local Windows licensing and installed software.'
$layout.Controls.Add($output,0,2)
$footer = New-Object System.Windows.Forms.Label
$footer.Dock = 'Fill'
$footer.Text = 'No product keys collected. No license modifications. Valid entitlements required.'
$layout.Controls.Add($footer,0,3)
function Add-Action([string]$Title,[scriptblock]$Handler) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Title
    $b.Size = New-Object System.Drawing.Size(180,42)
    $b.FlatStyle = 'Flat'
    $b.BackColor = [System.Drawing.Color]::FromArgb(46,72,104)
    $b.ForeColor = [System.Drawing.Color]::White
    $b.Add_Click($Handler)
    $buttons.Controls.Add($b)
}
function Open-Official([string]$Target) {
    try { Start-Process -FilePath $Target -ErrorAction Stop }
    catch { [void][System.Windows.Forms.MessageBox]::Show('Unable to open official page or settings.','Software License Manager') }
}
Add-Action 'Scan PC' {
    $form.UseWaitCursor = $true
    try { $output.Text = Get-LicenseReport }
    catch { $output.Text = 'Scan failed. Verify Windows PowerShell and CIM are available.' }
    finally { $form.UseWaitCursor = $false }
}
Add-Action 'Windows Activation' { Open-Official 'ms-settings:activation' }
Add-Action 'Microsoft Account' { Open-Official 'https://account.microsoft.com/services' }
Add-Action 'SketchUp Help' { Open-Official 'https://help.sketchup.com/' }
Add-Action 'Autodesk Account' { Open-Official 'https://manage.autodesk.com/' }
Add-Action 'Microsoft Support' { Open-Official 'https://support.microsoft.com/' }
Add-Action 'Save Report' {
    $dialog = New-Object System.Windows.Forms.SaveFileDialog
    $dialog.Filter = 'Text report (*.txt)|*.txt'
    $dialog.FileName = 'Software-License-Report.txt'
    try {
        if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            [IO.File]::WriteAllText($dialog.FileName,$output.Text)
        }
    } catch { [void][System.Windows.Forms.MessageBox]::Show('Report could not be saved.') }
    finally { $dialog.Dispose() }
}
[void]$form.ShowDialog()
$form.Dispose()
