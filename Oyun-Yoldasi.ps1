Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Speech
[System.Windows.Forms.Application]::EnableVisualStyles()
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Global hotkey (F9 / F10) icin Win32 RegisterHotKey
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class HotkeyHelper {
    [DllImport("user32.dll")]
    public static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);
    [DllImport("user32.dll")]
    public static extern bool UnregisterHotKey(IntPtr hWnd, int id);
}
"@

$script:oyunAdi = ""
$script:gorevAdi = ""
$script:cikisIstendi = $false

# ---------- Ana pencere ----------
$form = New-Object System.Windows.Forms.Form
$form.Text = "Oyun Yoldaşı"
$form.Size = New-Object System.Drawing.Size(560, 640)
$form.StartPosition = "CenterScreen"
$form.BackColor = [System.Drawing.Color]::FromArgb(24, 24, 28)
$form.ForeColor = [System.Drawing.Color]::White
$form.Font = New-Object System.Drawing.Font("Segoe UI", 10)

$baslik = New-Object System.Windows.Forms.Label
$baslik.Text = "🎮 Oyun Yoldaşı"
$baslik.Font = New-Object System.Drawing.Font("Segoe UI", 18, [System.Drawing.FontStyle]::Bold)
$baslik.ForeColor = [System.Drawing.Color]::FromArgb(255, 176, 0)
$baslik.Location = New-Object System.Drawing.Point(20, 15)
$baslik.AutoSize = $true
$form.Controls.Add($baslik)

$aciklama = New-Object System.Windows.Forms.Label
$aciklama.Text = "Oyuna gir, bu uygulama arka planda çalışsın.`nF9: overlay aç/kapat  •  F10: ekran görüntüsü al"
$aciklama.Location = New-Object System.Drawing.Point(20, 55)
$aciklama.AutoSize = $true
$form.Controls.Add($aciklama)

$lblOyun = New-Object System.Windows.Forms.Label
$lblOyun.Text = "Oyun adı:"
$lblOyun.Location = New-Object System.Drawing.Point(20, 105)
$lblOyun.AutoSize = $true
$form.Controls.Add($lblOyun)

$txtOyun = New-Object System.Windows.Forms.TextBox
$txtOyun.Location = New-Object System.Drawing.Point(20, 130)
$txtOyun.Size = New-Object System.Drawing.Size(500, 28)
$txtOyun.BackColor = [System.Drawing.Color]::FromArgb(40, 40, 48)
$txtOyun.ForeColor = [System.Drawing.Color]::White
$form.Controls.Add($txtOyun)

$lblGorev = New-Object System.Windows.Forms.Label
$lblGorev.Text = "Görev / yer adı (nerede takıldın?):"
$lblGorev.Location = New-Object System.Drawing.Point(20, 170)
$lblGorev.AutoSize = $true
$form.Controls.Add($lblGorev)

$txtGorev = New-Object System.Windows.Forms.TextBox
$txtGorev.Location = New-Object System.Drawing.Point(20, 195)
$txtGorev.Size = New-Object System.Drawing.Size(500, 28)
$txtGorev.BackColor = [System.Drawing.Color]::FromArgb(40, 40, 48)
$txtGorev.ForeColor = [System.Drawing.Color]::White
$form.Controls.Add($txtGorev)

$log = New-Object System.Windows.Forms.TextBox
$log.Multiline = $true
$log.ReadOnly = $true
$log.ScrollBars = "Vertical"
$log.Location = New-Object System.Drawing.Point(20, 460)
$log.Size = New-Object System.Drawing.Size(500, 120)
$log.BackColor = [System.Drawing.Color]::FromArgb(16, 16, 20)
$log.ForeColor = [System.Drawing.Color]::FromArgb(180, 255, 180)
$form.Controls.Add($log)

function Yaz([string]$mesaj) {
    $log.AppendText(("{0}  {1}`r`n" -f (Get-Date -Format "HH:mm:ss"), $mesaj))
}

function AramaMetni {
    $oyun = $txtOyun.Text.Trim()
    $gorev = $txtGorev.Text.Trim()
    if (-not $oyun) { Yaz "Önce oyun adını yaz kanka."; return $null }
    $script:oyunAdi = $oyun
    $script:gorevAdi = $gorev
    OverlayGuncelle
    return (@($oyun, $gorev) | Where-Object { $_ }) -join " "
}

function EkranGoruntusuAl {
    try {
        $klasor = Join-Path $env:USERPROFILE "Pictures\Oyun-Yoldasi"
        if (-not (Test-Path $klasor)) { New-Item -ItemType Directory -Path $klasor -Force | Out-Null }
        $dosya = Join-Path $klasor ("ekran-{0}.png" -f (Get-Date -Format "yyyyMMdd-HHmmss"))
        $ekran = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $bmp = New-Object System.Drawing.Bitmap($ekran.Width, $ekran.Height)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.CopyFromScreen($ekran.Location, [System.Drawing.Point]::Empty, $ekran.Size)
        $bmp.Save($dosya, [System.Drawing.Imaging.ImageFormat]::Png)
        $g.Dispose(); $bmp.Dispose()
        Yaz "Ekran görüntüsü kaydedildi: $dosya"
        Yaz "Bu görüntüyü Noor'a gönder, sana yön tarif etsin."
        return $dosya
    } catch {
        Yaz "Ekran görüntüsü alınamadı: $($_.Exception.Message)"
        return $null
    }
}

# ---------- Overlay penceresi ----------
$overlay = New-Object System.Windows.Forms.Form
$overlay.Text = "Oyun Yoldaşı Overlay"
$overlay.FormBorderStyle = "None"
$overlay.TopMost = $true
$overlay.ShowInTaskbar = $false
$overlay.Opacity = 0.82
$overlay.BackColor = [System.Drawing.Color]::FromArgb(18, 18, 22)
$overlay.Size = New-Object System.Drawing.Size(320, 110)
$calismaAlani = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$overlay.Location = New-Object System.Drawing.Point(($calismaAlani.Right - 335), 15)

$overlayBaslik = New-Object System.Windows.Forms.Label
$overlayBaslik.Text = "🎮 Oyun Yoldaşı"
$overlayBaslik.Font = New-Object System.Drawing.Font("Segoe UI", 11, [System.Drawing.FontStyle]::Bold)
$overlayBaslik.ForeColor = [System.Drawing.Color]::FromArgb(255, 176, 0)
$overlayBaslik.Location = New-Object System.Drawing.Point(12, 8)
$overlayBaslik.AutoSize = $true
$overlay.Controls.Add($overlayBaslik)

$overlayOzet = New-Object System.Windows.Forms.Label
$overlayOzet.Text = "Oyun seçilmedi"
$overlayOzet.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$overlayOzet.ForeColor = [System.Drawing.Color]::White
$overlayOzet.Location = New-Object System.Drawing.Point(12, 34)
$overlayOzet.Size = New-Object System.Drawing.Size(300, 36)
$overlay.Controls.Add($overlayOzet)

$overlayKisayol = New-Object System.Windows.Forms.Label
$overlayKisayol.Text = "F9: gizle/göster  •  F10: ekran görüntüsü"
$overlayKisayol.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$overlayKisayol.ForeColor = [System.Drawing.Color]::FromArgb(170, 170, 180)
$overlayKisayol.Location = New-Object System.Drawing.Point(12, 78)
$overlayKisayol.AutoSize = $true
$overlay.Controls.Add($overlayKisayol)

# Overlay suruklenebilir olsun
$script:surukleniyor = $false
foreach ($kontrol in @($overlay, $overlayBaslik, $overlayOzet, $overlayKisayol)) {
    $kontrol.Add_MouseDown({
        $script:surukleniyor = $true
        $script:suruklemeBaslangic = [System.Windows.Forms.Cursor]::Position
        $script:overlayBaslangic = $overlay.Location
    })
    $kontrol.Add_MouseMove({
        if ($script:surukleniyor) {
            $simdi = [System.Windows.Forms.Cursor]::Position
            $overlay.Location = New-Object System.Drawing.Point(
                ($script:overlayBaslangic.X + $simdi.X - $script:suruklemeBaslangic.X),
                ($script:overlayBaslangic.Y + $simdi.Y - $script:suruklemeBaslangic.Y))
        }
    })
    $kontrol.Add_MouseUp({ $script:surukleniyor = $false })
}

function OverlayGuncelle {
    if ($script:oyunAdi) {
        if ($script:gorevAdi) {
            $overlayOzet.Text = "$($script:oyunAdi)`nGörev: $($script:gorevAdi)"
        } else {
            $overlayOzet.Text = $script:oyunAdi
        }
    } else {
        $overlayOzet.Text = "Oyun seçilmedi"
    }
}

function OverlayDegistir {
    if ($overlay.Visible) {
        $overlay.Hide()
    } else {
        OverlayGuncelle
        $overlay.Show()
        $overlay.TopMost = $true
    }
}

# ---------- Dugmeler ----------
function DugmeEkle([string]$metin, [int]$y, [scriptblock]$tiklama) {
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $metin
    $btn.Location = New-Object System.Drawing.Point(20, $y)
    $btn.Size = New-Object System.Drawing.Size(500, 38)
    $btn.BackColor = [System.Drawing.Color]::FromArgb(255, 176, 0)
    $btn.ForeColor = [System.Drawing.Color]::Black
    $btn.FlatStyle = "Flat"
    $btn.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $btn.Add_Click($tiklama)
    $form.Controls.Add($btn)
    return $btn
}

DugmeEkle "🧭 Yol Tarifi Ara (Google)" 240 {
    $q = AramaMetni
    if ($q) {
        Start-Process ("https://www.google.com/search?q=" + [Uri]::EscapeDataString("$q walkthrough guide"))
        Yaz "Yol tarifi aranıyor: $q"
    }
} | Out-Null

DugmeEkle "▶ Video Rehber Ara (YouTube)" 286 {
    $q = AramaMetni
    if ($q) {
        Start-Process ("https://www.youtube.com/results?search_query=" + [Uri]::EscapeDataString("$q walkthrough"))
        Yaz "Video rehber aranıyor: $q"
    }
} | Out-Null

DugmeEkle "🗺 Harita Ara" 332 {
    $q = AramaMetni
    if ($q) {
        Start-Process ("https://www.google.com/search?q=" + [Uri]::EscapeDataString("$q interactive map"))
        Yaz "Harita aranıyor: $q"
    }
} | Out-Null

DugmeEkle "📸 Ekran Görüntüsü Al (F10)" 378 {
    EkranGoruntusuAl | Out-Null
} | Out-Null

DugmeEkle "🔊 Sesli Oku" 424 {
    $metin = "Kaybolduysan pusulaya bak, görev işaretini takip et. F10 ile ekran görüntüsü alıp Noor'a gönder, sana yön tarif etsin."
    if ($script:oyunAdi) { $metin = "$($script:oyunAdi) oynuyorsun. $metin" }
    try {
        $konusmaci = New-Object System.Speech.Synthesis.SpeechSynthesizer
        $konusmaci.SpeakAsync($metin) | Out-Null
        Yaz "Sesli okunuyor..."
    } catch {
        Yaz "Sesli okuma çalışmadı: $($_.Exception.Message)"
    }
} | Out-Null

$txtOyun.Add_TextChanged({
    $script:oyunAdi = $txtOyun.Text.Trim()
    OverlayGuncelle
})
$txtGorev.Add_TextChanged({
    $script:gorevAdi = $txtGorev.Text.Trim()
    OverlayGuncelle
})

# ---------- Sistem tepsisi ----------
$tepsi = New-Object System.Windows.Forms.NotifyIcon
$tepsi.Icon = [System.Drawing.SystemIcons]::Application
$tepsi.Text = "Oyun Yoldaşı (F9 overlay, F10 ekran görüntüsü)"
$tepsi.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$gosterItem = $menu.Items.Add("Göster / Gizle")
$menu.Items.Add("-") | Out-Null
$cikisItem = $menu.Items.Add("Çıkış")
$tepsi.ContextMenuStrip = $menu

function AnaPencereDegistir {
    if ($form.Visible) {
        $form.Hide()
    } else {
        $form.Show()
        $form.WindowState = "Normal"
        $form.Activate()
    }
}

$gosterItem.Add_Click({ AnaPencereDegistir })
$tepsi.Add_DoubleClick({ AnaPencereDegistir })

# ---------- Global hotkey dinleme ----------
Add-Type -ReferencedAssemblies System.Windows.Forms @"
using System;
using System.Windows.Forms;
public class HotkeyWindow : NativeWindow {
    public event Action<int> HotkeyPressed;
    public HotkeyWindow() {
        CreateHandle(new CreateParams());
    }
    protected override void WndProc(ref Message m) {
        const int WM_HOTKEY = 0x0312;
        if (m.Msg == WM_HOTKEY && HotkeyPressed != null) {
            HotkeyPressed(m.WParam.ToInt32());
        }
        base.WndProc(ref m);
    }
}
"@

$hotkeyPenceresi = New-Object HotkeyWindow
# VK_F9 = 0x78, VK_F10 = 0x79, modifier yok (0)
$f9Kayit = [HotkeyHelper]::RegisterHotKey($hotkeyPenceresi.Handle, 1, 0, 0x78)
$f10Kayit = [HotkeyHelper]::RegisterHotKey($hotkeyPenceresi.Handle, 2, 0, 0x79)

$hotkeyPenceresi.add_HotkeyPressed({
    param($id)
    if ($id -eq 1) {
        OverlayDegistir
    } elseif ($id -eq 2) {
        EkranGoruntusuAl | Out-Null
    }
})

$cikisItem.Add_Click({
    $script:cikisIstendi = $true
    [HotkeyHelper]::UnregisterHotKey($hotkeyPenceresi.Handle, 1) | Out-Null
    [HotkeyHelper]::UnregisterHotKey($hotkeyPenceresi.Handle, 2) | Out-Null
    $tepsi.Visible = $false
    $tepsi.Dispose()
    $overlay.Close()
    $form.Close()
    [System.Windows.Forms.Application]::Exit()
})

# Pencere kapatilinca kapanma, tepsiye kucul
$form.Add_FormClosing({
    param($gonderen, $e)
    if (-not $script:cikisIstendi) {
        $e.Cancel = $true
        $form.Hide()
        $tepsi.ShowBalloonTip(2000, "Oyun Yoldaşı", "Arka planda çalışıyorum. F9 overlay, F10 ekran görüntüsü. Çıkış için tepsi simgesine sağ tıkla.", [System.Windows.Forms.ToolTipIcon]::Info)
    }
})

Yaz "Oyun Yoldaşı hazır. Oyuna gir, arka planda çalışacağım."
Yaz "F9: overlay aç/kapat  •  F10: ekran görüntüsü al"
if (-not $f9Kayit) { Yaz "Uyarı: F9 kısayolu kaydedilemedi (başka uygulama kullanıyor olabilir)." }
if (-not $f10Kayit) { Yaz "Uyarı: F10 kısayolu kaydedilemedi (başka uygulama kullanıyor olabilir)." }

$overlay.Show()
[System.Windows.Forms.Application]::Run($form)
