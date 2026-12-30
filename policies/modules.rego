package modules

import rego.v1

# Local child modules travel with their parent Git repository.
approved_source(source) if {
    regex.match(`^\./([a-zA-Z0-9_-]+/)*[a-zA-Z0-9_-]+/?$`, source)
}

approved_source(source) if {
    regex.match(`^git::https://github\.com/michaelbrister/terraform-azurerm-[a-z0-9-]+\.git\?ref=(v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)|[a-f0-9]{40})$`, source)
}

approved_module(block) if {
    approved_source(block.source)
}

approved_module(block) if {
    regex.match(`^(registry\.terraform\.io/)?michaelbrister/[a-z0-9-]+/azurerm$`, block.source)
    regex.match(`^(= *)?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$`, block.version)
}

deny contains msg if {
    some name, blocks in input.module
    some block in blocks
    not approved_module(block)
    msg := sprintf("Module %s must use a local child or an approved AzureRM source pinned to an exact Registry version, stable Git tag or full commit", [name])
}

providers := {"hashicorp/azurerm", "azure/azapi"}

deny contains msg if {
    some config in input.terraform
    some group in config.required_providers
    some name, provider in group
    not approved_provider(provider)
    msg := sprintf("Provider %s must declare an approved source", [name])
}

approved_provider(provider) if {
    provider.source in providers
}
