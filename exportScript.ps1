Import-Module ActiveDirectory -ErrorAction Stop

$sources = @(
    @{
        Label  = 'Medewerkers'
        Server = 'AHS-ADM-DC15.arteveldehs.be'
        OU     = 'OU=Medewerkers_EnabledAccount,OU=Medewerkers,DC=arteveldehs,DC=be'
    }
    @{
        Label  = 'Stagiairs'
        Server = 'AHS-ADM-DC15.arteveldehs.be'
        OU     = 'OU=Stagiairs_EnabledAccount,OU=Medewerkers,DC=arteveldehs,DC=be'
    }
    @{
        Label  = 'Studenten 2026-27'
        Server = 'ldap-az.student.arteveldehs.be'
        OU     = 'OU=Studenten 2026-27,OU=Studenten,DC=student,DC=arteveldehs,DC=be'
    }
)

$users = @(foreach ($source in $sources) {
    $query = @{
        Server      = $source.Server
        SearchBase  = $source.OU
        SearchScope = 'Subtree'
        Filter      = 'Enabled -eq $true -and extensionAttribute4 -like "*"'
        Properties  = @('mail', 'extensionAttribute4', 'EmployeeID')
        ErrorAction = 'Stop'
    }

    try {
        $matchingUsers = @(Get-ADUser @query | Where-Object {
            $barcode = ([string]$_.extensionAttribute4).Trim()
            $barcode -ne '' -and $barcode -ne '000000000000'
        })
    }
    catch {
        throw "Export stopped. Query failed for $($source.Label). $($_.Exception.Message)"
    }

    Write-Host "$($source.Label): $($matchingUsers.Count) accounts"
    $matchingUsers
})

if ($users.Count -eq 0) {
    throw 'No enabled accounts with barcodes were found. No CSV was written.'
}

$path = Join-Path ([Environment]::GetFolderPath('Desktop')) 'KISKIS-roster.csv'

$users |
    Sort-Object Surname, GivenName |
    Select-Object @{Name='Email';      Expression={$_.mail}},
                  @{Name='Voornaam';   Expression={$_.GivenName}},
                  @{Name='Naam';       Expression={$_.Surname}},
                  @{Name='Barcode';    Expression={([string]$_.extensionAttribute4).Trim()}},
                  @{Name='EmployeeID'; Expression={[string]$_.EmployeeID}} |
    Export-Csv -LiteralPath $path -Delimiter ';' -Encoding UTF8 -NoTypeInformation -ErrorAction Stop

Write-Host "Exported $($users.Count) accounts to $path"