package github

import rego.v1

pinned(ref) if {
    regex.match(`^[^@[:space:]]+@[a-f0-9]{40}$`, ref)
}

pinned(ref) if {
    startswith(ref, "./")
    not ".." in split(ref, "/")
}

pinned(ref) if {
    regex.match(`^docker://[^@[:space:]]+@sha256:[a-f0-9]{64}$`, ref)
}

deny contains msg if {
    some name, job in input.jobs
    job.uses
    not pinned(job.uses)
    msg := sprintf("Job %s must pin its reusable workflow to a full commit", [name])
}

deny contains msg if {
    some name, job in input.jobs
    some i, step in job.steps
    step.uses
    not pinned(step.uses)
    msg := sprintf("Job %s step %d must pin its external action to a full commit or image digest", [name, i+1])
}
