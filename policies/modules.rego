package modules

import rego.v1

default cloud := "azurerm"
cloud := data.context.provider

# Local child modules travel with their parent Git repository.
approved_source(source) if {
    regex.match(`^\./([a-zA-Z0-9_-]+/)*[a-zA-Z0-9_-]+/?$`, source)
}

approved_source(source) if {
    startswith(source, sprintf("git::https://github.com/michaelbrister/terraform-%s-", [cloud]))
    regex.match(`^git::https://github\.com/michaelbrister/terraform-(azurerm|aws|google)-[a-z0-9-]+\.git\?ref=(v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)|[a-f0-9]{40})$`, source)
}

deny contains msg if {
    some name, blocks in input.module
    some block in blocks
    not approved_source(block.source)
    msg := sprintf("Module %s must use a local child or a same-cloud GitHub module pinned to a stable tag or full commit", [name])
}

deny contains msg if {
    some config in input.terraform
    some group in config.required_providers
    some name, provider in group
    not approved_provider(provider)
    msg := sprintf("Provider %s must declare an approved source", [name])
}

approved_provider(provider) if {
    provider.source in data.clouds.sources[cloud]
}
