Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$form = New-Object System.Windows.Forms.Form
$form.Text = "Oyun Yoldasi - Sakir"
$form.Size = New-Object System.Drawing.Size(900,680)
$form.StartPosition = "CenterScreen"
$form.BackColor = [System.Drawing.Color]::FromArgb(18,24,32)
$form.ForeColor = [System.Drawing.Color]::FromArgb(245,240,230)
$form.Font = New-Object System.Drawing.Font("Segoe UI",11)
$title = New-Object System.Windows.Forms.Label
$title.Text = "OYUN YOLDASI"
$title.Font = New-Object System.Drawing.Font("Segoe UI",24,[System.Drawing.FontStyle]::Bold)
$title.ForeColor = [System.Drawing.Color]::FromArgb(64,224,208)
$title.Location = New-Object System.Drawing.Point(24,18)
$title.AutoSize = $true
$form.Controls.Add($title)
$sub = New-Object System.Windows.Forms.Label
$sub.Text = "Kayboldugunda oyun ve gorev adini yaz, yol tarifini bulalim."
$sub.Location = New-Object System.Drawing.Point(26,62)
$sub.AutoSize = $true
$form.Controls.Add($sub)
$oyun = New-Object System.Windows.Forms.TextBox
$oyun.Location = New-Object System.Drawing.Point(24,100)
$oyun.Size = New-Object System.Drawing.Size(400,32)
$oyun.Text = "Oyun adi (orn. Elden Ring)"
$form.Controls.Add($oyun)
$gorev = New-Object System.Windows.Forms.TextBox
$gorev.Location = New-Object System.Drawing.Point(440,100)
$gorev.Size = New-Object System.Drawing.Size(400,32)
$gorev.Text = "Gorev / yer adi"
$form.Controls.Add($gorev)
$log = New-Object System.Windows.Forms.TextBox
$log.Multiline = $true
$log.ScrollBars = "Vertical"
$log.ReadOnly = $true
$log.Location = New-Object System.Drawing.Point(24,300)
$log.Size = New-Object System.Drawing.Size(816,300)
$log.BackColor = [System.Drawing.Color]::FromArgb(36,33,30)
$log.ForeColor = [System.Drawing.Color]::FromArgb(245,240,230)
$form.Controls.Add($log)
function Yaz($m){ $log.AppendText("$m`r`n"); $log.SelectionStart=$log.Text.Length; $log.ScrollToCaret() }
function Dugme($metin,$x,$y,$aksiyon){
  $b=New-Object System.Windows.Forms.Button
  $b.Text=$metin; $b.Location=New-Object System.Drawing.Point($x,$y); $b.Size=New-Object System.Drawing.Size(260,52)
  $b.BackColor=[System.Drawing.Color]::FromArgb(64,224,208); $b.ForeColor=[System.Drawing.Color]::FromArgb(18,24,32)
  $b.FlatStyle="Flat"; $b.Font=New-Object System.Drawing.Font("Segoe UI",11,[System.Drawing.FontStyle]::Bold)
  $b.Add_Click($aksiyon); $form.Controls.Add($b)
}
Dugme "Yol Tarifi Ara" 24 160 {
  $q=[uri]::EscapeDataString("$($oyun.Text) $($gorev.Text) walkthrough guide where to go")
  Start-Process "https://www.google.com/search?q=$q"
  Yaz "Yol tarifi arandi: $($oyun.Text) - $($gorev.Text)"
}
Dugme "Video Rehber Ara" 304 160 {
  $q=[uri]::EscapeDataString("$($oyun.Text) $($gorev.Text) walkthrough")
  Start-Process "https://www.youtube.com/results?search_query=$q"
  Yaz "Video rehber arandi."
}
Dugme "Harita Ara" 584 160 {
  $q=[uri]::EscapeDataString("$($oyun.Text) interactive map $($gorev.Text)")
  Start-Process "https://www.google.com/search?q=$q"
  Yaz "Harita arandi."
}
Dugme "Ekran Goruntusu Al" 24 228 {
  $klasor=Join-Path $env:USERPROFILE "Pictures\Oyun-Yoldasi"
  New-Item -ItemType Directory -Path $klasor -Force | Out-Null
  $dosya=Join-Path $klasor ("ekran-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".png")
  $ekran=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp=New-Object System.Drawing.Bitmap($ekran.Width,$ekran.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($ekran.Location,[System.Drawing.Point]::Empty,$ekran.Size)
  $bmp.Save($dosya,[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  Yaz "Ekran goruntusu kaydedildi: $dosya"
  Yaz "Bu goruntuyu Noor'a gonder, yon tarifini soylesin."
}
Dugme "Sesli Oku" 304 228 {
  Add-Type -AssemblyName System.Speech
  $s=New-Object System.Speech.Synthesis.SpeechSynthesizer
  $s.Speak("Kaybolma kanka. Gorev isaretini takip et, pusulada hedef yonune don.")
  Yaz "Sesli okundu."
}
Dugme "Uygulamayi Guncelle" 584 228 {
  Yaz "Guncelleme GitHub deposundan yapilir: zyrox033/oyun-yoldasi"
}
Yaz "Hazir kanka. Oyun ve gorev adini yaz, yol tarifini arayalim."
[void]$form.ShowDialog()
