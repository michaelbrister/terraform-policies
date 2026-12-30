package tests

import rego.v1
import data.modules
import data.github

base := "git::https://github.com/michaelbrister/terraform-azurerm-monitor-metric-alert.git?ref="
sha := "0123456789abcdef0123456789abcdef01234567"

test_approved_sources if {
    every src in ["./modules/child", concat("", [base, sha]), concat("", [base, "v0.1.0"])] {
        modules.approved_source(src)
    }
}

test_bad_sources if {
    every src in ["../sibling", "./foo/../external", concat("", [base, "main"]), concat("", [base, "v1.2"]), concat("", [base, "v1.0.1&depth=1"]), "git::https://github.com/other/terraform-azurerm-demo.git?ref=v1.0.1"] {
        not modules.approved_source(src)
    }
}

test_provider_source if {
    records := modules.deny with input as {"terraform": [{"required_providers": [{"good": {"source": "hashicorp/azurerm"}, "bad": {"source": "other/provider"}, "missing": {"version": "1"}}]}]}
    count(records) == 2
}

test_actions if {
    github.pinned(concat("", ["actions/checkout@", sha]))
    github.pinned("./.github/actions/local")
    not github.pinned("actions/checkout@v4")
    not github.pinned("some/workflow@main")
}

test_job_and_steps if {
    records := github.deny with input as {"jobs": {"caller": {"uses": "org/repo/.github/workflows/test.yml@main"}, "check": {"steps": [{"uses": "actions/checkout@v4"}, {"run": "true"}]}}}
    count(records) == 2
}

test_cloud_boundaries if {
    every key, provider in {"aws": "hashicorp/aws", "azurerm": "hashicorp/azurerm", "google": "hashicorp/google-beta"} {
        src := sprintf("git::https://github.com/michaelbrister/terraform-%s-demo.git?ref=v1.0.0", [key])
        modules.approved_source(src) with data.context.provider as key
        modules.approved_provider({"source": provider}) with data.context.provider as key
        not modules.approved_provider({"source": "unknown/test"}) with data.context.provider as key
    }
}

test_other_cloud if {
    not modules.approved_source(concat("", [base, sha])) with data.context.provider as "aws"
    not modules.approved_provider({"source":"hashicorp/aws"}) with data.context.provider as "google"
    not modules.approved_source("michaelbrister/network/aws")
}
