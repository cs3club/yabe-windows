# Pester v5 mocked unit tests for Yabe Windows dc01 PowerShell scripts.
# Runs cross-platform on Linux GitHub-hosted runners using pwsh (no Windows VM needed).

BeforeAll {
    $script:CreateGpoPath = Join-Path $PSScriptRoot '../roles/dc01/files/create_gpo.ps1'
    $script:SetGpoRegPath = Join-Path $PSScriptRoot '../roles/dc01/files/set_gpo_registry_value.ps1'

    # Provide stub cmdlets on Linux where Windows GroupPolicy RSAT module is absent
    function global:Get-GPO {
        [CmdletBinding()]
        param([switch]$All)
    }
    function global:New-GPO {
        [CmdletBinding()]
        param([string]$Name, [string]$Comment)
    }
    function global:Get-GPRegistryValue {
        [CmdletBinding()]
        param([string]$Name, [string]$Key, [string]$ValueName)
    }
    function global:Set-GPRegistryValue {
        [CmdletBinding()]
        param([string]$Name, [string]$Key, [string]$ValueName, [string]$Type, [object]$Value)
    }
}

Describe 'create_gpo.ps1' {
    BeforeEach {
        $global:Ansible = @{ Changed = $false }
    }

    It 'parses cleanly with zero PowerShell syntax errors' {
        $tokens = $null
        $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($script:CreateGpoPath, [ref]$tokens, [ref]$errors) | Out-Null
        $errors | Should -BeNullOrEmpty
    }

    It 'creates a missing GPO and sets Ansible.Changed = true' {
        Mock Get-GPO { return @() }
        Mock New-GPO { return [pscustomobject]@{ DisplayName = $Name; Description = $Comment } }

        & $script:CreateGpoPath -Name 'Yabe-Test-GPO' -Comment 'Initial comment'

        $global:Ansible.Changed | Should -BeTrue
        Should -Invoke New-GPO -Times 1 -Exactly -ParameterFilter {
            $Name -eq 'Yabe-Test-GPO' -and $Comment -eq 'Initial comment'
        }
    }

    It 'is idempotent when GPO exists with matching comment' {
        Mock Get-GPO {
            return @([pscustomobject]@{ DisplayName = 'Yabe-Test-GPO'; Description = 'Same comment' })
        }
        Mock New-GPO {}

        & $script:CreateGpoPath -Name 'Yabe-Test-GPO' -Comment 'Same comment'

        $global:Ansible.Changed | Should -BeFalse
        Should -Invoke New-GPO -Times 0 -Exactly
    }

    It 'updates comment when it differs and marks changed' {
        $fakeGpo = [pscustomobject]@{ DisplayName = 'Yabe-Test-GPO'; Description = 'Old' }
        Mock Get-GPO { return @($fakeGpo) }
        Mock New-GPO {}

        & $script:CreateGpoPath -Name 'Yabe-Test-GPO' -Comment 'Updated'

        $global:Ansible.Changed | Should -BeTrue
        $fakeGpo.Description | Should -Be 'Updated'
        Should -Invoke New-GPO -Times 0 -Exactly
    }

    It 'honors -WhatIf without calling New-GPO' {
        Mock Get-GPO { return @() }
        Mock New-GPO {}

        & $script:CreateGpoPath -Name 'Yabe-Check-GPO' -Comment 'Dry run' -WhatIf

        $global:Ansible.Changed | Should -BeTrue
        Should -Invoke New-GPO -Times 0 -Exactly
    }
}

Describe 'set_gpo_registry_value.ps1' {
    BeforeEach {
        $global:Ansible = @{ Changed = $false }
    }

    It 'parses cleanly with zero PowerShell syntax errors' {
        $tokens = $null
        $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($script:SetGpoRegPath, [ref]$tokens, [ref]$errors) | Out-Null
        $errors | Should -BeNullOrEmpty
    }

    It 'sets missing DWord value and casts string input to [int]' {
        Mock Get-GPRegistryValue { throw 'Not found' }
        Mock Set-GPRegistryValue {}

        & $script:SetGpoRegPath -Name 'Yabe-GPO' -Key 'HKLM\Software\Test' -ValueName 'Enabled' -Type 'DWord' -Value '1'

        $global:Ansible.Changed | Should -BeTrue
        Should -Invoke Set-GPRegistryValue -Times 1 -Exactly -ParameterFilter {
            $Type -eq 'DWord' -and $Value -is [int] -and $Value -eq 1
        }
    }

    It 'is idempotent when current value matches (including trailing null stripping)' {
        Mock Get-GPRegistryValue {
            return [pscustomobject]@{ Type = 'String'; Value = "hello`0" }
        }
        Mock Set-GPRegistryValue {}

        & $script:SetGpoRegPath -Name 'Yabe-GPO' -Key 'HKLM\Software\Test' -ValueName 'Banner' -Type 'String' -Value 'hello'

        $global:Ansible.Changed | Should -BeFalse
        Should -Invoke Set-GPRegistryValue -Times 0 -Exactly
    }

    It 'updates MultiString value when array differs' {
        Mock Get-GPRegistryValue {
            return [pscustomobject]@{ Type = 'MultiString'; Value = @('a', 'b') }
        }
        Mock Set-GPRegistryValue {}

        & $script:SetGpoRegPath -Name 'Yabe-GPO' -Key 'HKLM\Software\Test' -ValueName 'List' -Type 'MultiString' -Value @('a', 'c')

        $global:Ansible.Changed | Should -BeTrue
        Should -Invoke Set-GPRegistryValue -Times 1 -Exactly
    }

    It 'honors -WhatIf without calling Set-GPRegistryValue' {
        Mock Get-GPRegistryValue { throw 'Missing' }
        Mock Set-GPRegistryValue {}

        & $script:SetGpoRegPath -Name 'Yabe-GPO' -Key 'HKLM\Software\Test' -ValueName 'Enabled' -Type 'DWord' -Value 1 -WhatIf

        $global:Ansible.Changed | Should -BeTrue
        Should -Invoke Set-GPRegistryValue -Times 0 -Exactly
    }
}
