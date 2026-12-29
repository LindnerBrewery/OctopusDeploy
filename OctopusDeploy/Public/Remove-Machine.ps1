function Remove-Machine {
    <#
.SYNOPSIS
    Deletes a machine (deployment target)
.DESCRIPTION
    Deletes a machine from Octopus. Asks for confirmation before each deletion, unless -Force or -Confirm:$false is used.
    A name with wildcards has to match exactly one machine. To delete several machines, pipe them in from Get-Machine.
.EXAMPLE
    PS C:\> Remove-Machine -Name "web-server-01"
    Deletes the machine "web-server-01" after confirmation
.EXAMPLE
    PS C:\> Remove-Machine "Machines-123" -Force
    Deletes the machine with the ID Machines-123 without asking
.EXAMPLE
    PS C:\> Get-Machine -Tenant "Customer A" | Remove-Machine -WhatIf
    Shows which machines of the tenant "Customer A" would be deleted, without changing anything
.EXAMPLE
    PS C:\> "web-server-01", "web-server-02" | Remove-Machine -Confirm:$false
    Deletes both machines without asking
.INPUTS
    Octopus.Client.Model.MachineResource or System.String (machine name or ID)
.OUTPUTS
    None
#>
    [CmdletBinding(SupportsShouldProcess = $true,
        ConfirmImpact = 'High')]
    [OutputType([Void])]
    param (
        # The machine to delete. Machine object, name or ID
        [Parameter(Mandatory = $true,
            ValueFromPipeline = $true,
            Position = 0)]
        [ValidateNotNullOrEmpty()]
        [Alias('Name')]
        [MachineSingleTransformation()]
        [Octopus.Client.Model.MachineResource]
        $Machine,
        # Skips the confirmation question. -WhatIf still prevents any change
        [Parameter(Mandatory = $false)]
        [switch]
        $Force
    )
    begin {
        try {
            ValidateConnection
        } catch {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }
    process {
        # -Force only skips the confirmation question. ShouldProcess is still called, so -WhatIf works together with -Force
        if ($Force) {
            $ConfirmPreference = 'None'
        }
        if ($PSCmdlet.ShouldProcess("$($Machine.Name) ($($Machine.Id))", "Delete machine")) {
            try {
                $null = $repo._repository.Machines.Delete($Machine)
                Write-Host ("Removed machine {0}" -f $Machine.Name)
            } catch {
                $PSCmdlet.WriteError($_)
            }
        }
    }
    end {}
}
