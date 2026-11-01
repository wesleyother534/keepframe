Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class WinUtil {
    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, int dwExtraInfo);
    [DllImport("user32.dll")]
    public static extern bool SetCursorPos(int x, int y);
    public const uint MOUSEEVENTF_LEFTDOWN = 0x0002;
    public const uint MOUSEEVENTF_LEFTUP = 0x0004;
    public static void Click(int x, int y) {
        SetCursorPos(x, y);
        System.Threading.Thread.Sleep(100);
        mouse_event(MOUSEEVENTF_LEFTDOWN, 0, 0, 0, 0);
        System.Threading.Thread.Sleep(100);
        mouse_event(MOUSEEVENTF_LEFTUP, 0, 0, 0, 0);
    }
}
'@
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName System.Windows.Forms

$chrome = [System.Windows.Automation.AutomationElement]::RootElement.FindAll(
    [System.Windows.Automation.TreeScope]::Children,
    [System.Windows.Automation.Condition]::TrueCondition
) | Where-Object { $_.Current.Name -like '*Partner Center*' } | Select-Object -First 1

if (-not $chrome) {
    Write-Output "Chrome window not found!"
    exit 1
}

[WinUtil]::SetForegroundWindow([IntPtr]$chrome.Current.NativeWindowHandle)
Start-Sleep -Milliseconds 300

$doc = $chrome.FindFirst([System.Windows.Automation.TreeScope]::Descendants, (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::Document)))

function Set-InputByName($name, $text) {
    $e = $doc.FindFirst([System.Windows.Automation.TreeScope]::Descendants, (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, $name)))
    if ($e) {
        try { $e.GetCurrentPattern([System.Windows.Automation.ScrollItemPattern]::Pattern).ScrollIntoView() } catch {}
        Start-Sleep -Milliseconds 250
        $r = $e.Current.BoundingRectangle
        $cx = [int]($r.Left + 60)
        $cy = [int]($r.Top + 25)
        [WinUtil]::Click($cx, $cy)
        Start-Sleep -Milliseconds 200
        [System.Windows.Forms.Clipboard]::SetText($text)
        [System.Windows.Forms.SendKeys]::SendWait('^a')
        Start-Sleep -Milliseconds 100
        [System.Windows.Forms.SendKeys]::SendWait('^v')
        Start-Sleep -Milliseconds 300
        $val = ""
        try { $val = $e.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value } catch {}
        Write-Output "Field '$name': Set length $($val.Length)"
    } else {
        Write-Output "Field '$name' not found!"
    }
}

$trDesc = @"
KeepFrame, DINOv2 yapay zeka vektorleri ve algisal ozetlerle seri cekimleri ve ayni acidan cekilmis benzer fotograflari tamamen yerel olarak gruplayan modern bir Windows masaustu uygulamasidir. En iyi kareyi zahmetsizce bulmaniza, gereksiz benzer veya yinelenen kopyalari guvenle Geri Donusum Kutusu'na veya karantinaya tasimaniza yardimci olur.

One Cikan Ozellikler:
* Yerel Yapay Zeka: Fotograflariniz asla internete yuklenmez; tum analiz cihazinizda yapilir.
* Seri Cekim ve Kopya Tespiti: Ayni acidan cekilen fotograflari ve gereksiz kopyalari aninda gruplar.
* Guvenli Temizlik: Istenmeyen fotograflar kalici silinmez, Windows Geri Donusum Kutusu'na gonderilir (geri alma destekli).
* GPU Hizlandirma: DirectX 12 DirectML ile ekran karti uzerinden yuksek hizli analiz.
* Genis Format Destegi: RAW, HEIC, JPEG, PNG ve WebP dosyalarini destekler.
"@

Set-InputByName "Description*" $trDesc
Set-InputByName "What's new in this version" "KeepFrame Windows icin ilk surum: Yerel yapay zeka ve DirectML GPU hizlandirmali benzer ve kopya fotograf ayiklayici."
Set-InputByName "Product features" "DINOv2 ile yerel yapay zeka fotograf gruplama"
Set-InputByName "Short description" "En iyi kareyi saklayin, gerisini temizleyin. Yerel yapay zeka destekli benzer ve yinelenen fotograf bulucu."
Set-InputByName "Copyright and trademark info" "Copyright (c) 2026 kumrulabs"
Set-InputByName "Additional license terms" "GNU General Public License v3.0 veya ustu (GPL-3.0-or-later)."
Set-InputByName "Developed by" "kumrulabs"

Write-Output "All Turkish fields processed."
