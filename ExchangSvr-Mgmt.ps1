<#This script has basic cmdlets for Exchange management #>
#Open exchange powershell or a pssession to exchange powershell

#### collecting information #######
#pull exchange server details
Get-ExchangeServer

#retreive a mailbox detail
Get-Mailbox User1 / -resultsize 1 | Select-Object Name,EmailAddresses  #either User 1 or -resultsize

#view databases
Get-MailboxDatabase | Format-Table Name,Server,EdbFilePath

#check mailbox size
Get-MailboxStatistics User1 | Select-Object DisplayName,TotalItemSize,Itemcount

#get distribution groups
Get-DistributionGroup

#get dg members
Get-DistributionGroupMember "dg"

#all mailbox statistics
Get-Mailbox |
Get-MailboxStatistics |
Sort-Object TotalItemSize -Descending

###### creating and managing ########
#creating new mailbox
New-Mailbox `
-Name "John Smith" `
-UserPrincipalName john@contoso.com `
-Password (ConvertTo-SecureString "P@ssw0rd" -AsPlainText -Force)

#after creation enable it
Enable-Mailbox John

#creating dg
New-DistributionGroup `
-Name "HR Team" `
-Alias HRTeam

# add a new member to dg
Add-DistributionGroupMember `
-Identity "HR Team" `
-Member User1

###### Managing Mailflow #######
Get-SendConnector

Get-ReceiveConnector

#check for mail health
Get-Queue # 0 - healthy

Get-Message 

####### Basic troubleshooting ######
#check exchange services
Get-Service *exchange*
#for running servcies
Get-Service *exchange* |
Where-Object {$_.Status -eq "Running"}

#check database health status
Get-MailboxDatabaseCopyStatus #Mounted,Healthy - good

#connectivity and transport check
Test-Mailflow
Get-TransportService

