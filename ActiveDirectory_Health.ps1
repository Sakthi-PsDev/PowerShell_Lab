#Active Directory Auditing
#Areas to check
# DC: DC availability, FSMO holders, REPL status, SYSVOL status, DNS health, Time sync

# AD Objects, groups, computers, OUs, Pwd policies, REPL health, DNS health, Event log - DS, DNS, DFS replication errors

Import-Module ActiveDirectory

$Report = @()

# Domain Information
$Domain = Get-ADDomain
$Forest = Get-ADForest

$Report += [PSCustomObject]@{
    Check  = "Domain Name"
    Status = $Domain.DNSRoot
}

$Report += [PSCustomObject]@{
    Check  = "Forest Name"
    Status = $Forest.Name
}

# User Statistics
$Users = Get-ADUser -Filter *
$DisabledUsers = Get-ADUser -Filter {Enabled -eq $false}

$Report += [PSCustomObject]@{
    Check  = "Total Users"
    Status = $Users.Count
}

$Report += [PSCustomObject]@{
    Check  = "Disabled Users"
    Status = $DisabledUsers.Count
}

# Locked Accounts
$LockedUsers = Search-ADAccount -LockedOut

$Report += [PSCustomObject]@{
    Check  = "Locked Accounts"
    Status = $LockedUsers.Count
}

# Password Never Expires
$PwdNeverExpire = Get-ADUser -Filter * `
-Properties PasswordNeverExpires |
Where-Object {$_.PasswordNeverExpires}

$Report += [PSCustomObject]@{
    Check  = "Password Never Expires"
    Status = $PwdNeverExpire.Count
}

# Computers
$Computers = Get-ADComputer -Filter *

$Report += [PSCustomObject]@{
    Check  = "Total Computers"
    Status = $Computers.Count
}

# Domain Controllers
$DCs = Get-ADDomainController -Filter *

$Report += [PSCustomObject]@{
    Check  = "Domain Controllers"
    Status = $DCs.Count
}

$Report | Format-Table -AutoSize

#Replication status
Get-ADReplicationFailure -Target * |
Select-Object Server,FailureCount,FirstFailureTime

# ==========================
# Replication Health Section
# ==========================

$ReplicationHealth = [PSCustomObject]@{

    TotalReplicationLinks = 0
    HealthyReplicationLinks = 0
    FailedReplicationLinks = 0
    HealthScore = 0

    ReplicationFailures = @()
    FailedPartners = @()
    StaleReplication = @()
}

# Replication Partner Metadata

$ReplicationPartners = Get-ADReplicationPartnerMetadata `
    -Target * `
    -Scope Forest `
    -ErrorAction SilentlyContinue

$ReplicationHealth.TotalReplicationLinks = $ReplicationPartners.Count

# Failed Replication Links

$FailedPartners = $ReplicationPartners |
Where-Object {
    $_.ConsecutiveReplicationFailures -gt 0
}

$ReplicationHealth.FailedPartners = $FailedPartners

$ReplicationHealth.FailedReplicationLinks = $FailedPartners.Count

# Healthy Replication Links

$HealthyPartners = $ReplicationPartners |
Where-Object {
    $_.ConsecutiveReplicationFailures -eq 0
}

$ReplicationHealth.HealthyReplicationLinks = $HealthyPartners.Count

# Health Score

if ($ReplicationHealth.TotalReplicationLinks -gt 0)
{
    $ReplicationHealth.HealthScore =
        [math]::Round(
            (
                $ReplicationHealth.HealthyReplicationLinks /
                $ReplicationHealth.TotalReplicationLinks
            ) * 100,
            2
        )
}

# Forest-Wide Replication Failures

$ReplicationHealth.ReplicationFailures =
Get-ADReplicationFailure `
    -Target * `
    -Scope Forest `
    -ErrorAction SilentlyContinue

# Stale Replication (>24 hours)

$ReplicationHealth.StaleReplication =
$ReplicationPartners |
Where-Object {
    $_.LastReplicationSuccess -lt (Get-Date).AddHours(-24)
}

# Optional Summary Object

$ReplicationSummary = [PSCustomObject]@{

    TotalLinks      = $ReplicationHealth.TotalReplicationLinks
    HealthyLinks    = $ReplicationHealth.HealthyReplicationLinks
    FailedLinks     = $ReplicationHealth.FailedReplicationLinks
    ReplicationHealthPercent = $ReplicationHealth.HealthScore

    ReplicationFailureCount =
        @($ReplicationHealth.ReplicationFailures).Count

    StaleReplicationCount =
        @($ReplicationHealth.StaleReplication).Count
}

$Report += [PSCustomObject]@{
    Check  = "Replication Health %"
    Status = $ReplicationSummary.ReplicationHealthPercent
}

$Report += [PSCustomObject]@{
    Check  = "Replication Failures"
    Status = $ReplicationSummary.ReplicationFailureCount
}

$Report += [PSCustomObject]@{
    Check  = "Stale Replication Links"
    Status = $ReplicationSummary.StaleReplicationCount
}

#HTML dashboard 
$Report | ConvertTo-Html `
-Title "Active Directory Health Report" |
Out-File "C:\Reports\ADHealth.html"