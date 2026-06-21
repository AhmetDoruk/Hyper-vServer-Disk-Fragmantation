# Hyper-V Sanal Makine Diskleri Fragmantasyon Raporu
# Not: Bu script Yönetici hakları ile çalıştırılmalıdır.

# Yönetici hakları kontrolü
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Warning "Bu scriptin disk bilgilerini okuyabilmesi için PowerShell'i Yönetici (Run as Administrator) olarak çalıştırmalısınız."
    return
}

Write-Host "Sanal makineler ve disk bilgileri toplanıyor. Lütfen bekleyin..." -ForegroundColor Cyan

$rapor = @()
$vms = Get-VM

foreach ($vm in $vms) {
    # Sanal makineye bağlı tüm disk sürücülerini al
    $disks = $vm | Get-VMHardDiskDrive
    
    foreach ($disk in $disks) {
        # Sadece VHD veya VHDX uzantılı dosyaları işle (ISO veya Pass-through diskleri atla)
        if ($disk.Path -match "\.vhdx?$") {
            try {
                # VHD bilgisini çek
                $vhdInfo = Get-VHD -Path $disk.Path -ErrorAction Stop
                $frag = $vhdInfo.FragmentationPercentage

                # Rapor objesini oluştur
                $rapor += [PSCustomObject]@{
                    'VM Adı'           = $vm.Name
                    'Durum'            = $vm.State
                    'Disk Tipi'        = $vhdInfo.VhdType
                    'Boyut (GB)'       = [math]::Round(($vhdInfo.FileSize / 1GB), 2)
                    'Fragmantasyon(%)' = if ($null -ne $frag) { [math]::Round($frag, 2) } else { 0 }
                    'Disk Yolu'        = $disk.Path
                }
            } catch {
                # Diske erişilemezse (Örn: kilitli dosya, yetki sorunu vb.)
                $rapor += [PSCustomObject]@{
                    'VM Adı'           = $vm.Name
                    'Durum'            = $vm.State
                    'Disk Tipi'        = "Bilinmiyor"
                    'Boyut (GB)'       = "N/A"
                    'Fragmantasyon(%)' = "Erişim Hatası"
                    'Disk Yolu'        = $disk.Path
                }
            }
        }
    }
}

# Çıktıyı konsola tablo formatında ver
if ($rapor.Count -gt 0) {
    $rapor | Sort-Object 'Fragmantasyon(%)' -Descending | Format-Table -AutoSize
    Write-Host "Toplam $($rapor.Count) adet sanal disk tarandı." -ForegroundColor Green
} else {
    Write-Host "Sistemde taranacak VHD/VHDX formatında disk bulunamadı." -ForegroundColor Yellow
}
