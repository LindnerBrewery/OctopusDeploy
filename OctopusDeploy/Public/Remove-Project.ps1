function Remove-Project {
    <#
.SYNOPSIS
    Removes an release of a project
.DESCRIPTION
    Removes an release of a project. If no version is provided the latest release will be removed

.EXAMPLE
    PS C:\> Remove-Project -Project "Install Project"
    Removes the project "Install Project"
.EXAMPLE
    PS C:\> Get-Project "Install Project" | Remove-Project -confirm:$false
    Deletes the project "Install Project"


#>
    [CmdletBinding(SupportsShouldProcess = $true,
        ConfirmImpact = 'High')]
    param (
        # Parameter help description
        [Parameter(mandatory = $true,
            ValueFromPipeline = $true,
            Position = 0)]
        [ValidateNotNullOrEmpty()]
        [ProjectSingleTransformation()]
        [Octopus.Client.Model.ProjectResource]
        $Project,
        # Skips the confirmation question. -WhatIf still prevents any change
        [switch]$Force

    )
    begin {
        try {
            ValidateConnection
        }
        catch {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }
    process {
        # -Force only skips the confirmation question. ShouldProcess is still called, so -WhatIf works together with -Force
        if ($Force) {
            $ConfirmPreference = 'None'
        }
        if ($PSCmdlet.ShouldProcess("$($Project.name)", "Delete project")) {
            try {
                $repo._repository.Projects.Delete($Project)
                Write-Host ("Removed project {0}" -f $Project.name)
            } catch {
                Throw $_
            }
        }
    }

    end {}
}
