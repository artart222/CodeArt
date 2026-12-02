function Get-Thing {
    param($Name)
    if ($Name) {
        Write-Output $Name
    }
}
