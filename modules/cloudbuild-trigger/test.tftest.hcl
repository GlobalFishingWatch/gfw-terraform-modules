mock_provider "google" {
  # Mocking disables real API calls and avoids credential requirements
}

variables {
  repo_name    = "my-app-repo"
  repo_owner   = "my-org"
  branch       = "my-branch" # Testing a 'my-branch' branch trigger
  tag          = null        # Not a tag trigger
  invert_regex = false

  registry_artifact = "my-docker-registry"
  infra_project     = "mock-infra-project"
  registry_location = "us-central1"
  trigger_location  = "us-central1"
  dockerfile_path   = "path/to/test.Dockerfile"
}

run "basic_branch_trigger_creation_plan" {
  command = plan

  assert {
    condition     = google_cloudbuild_trigger.trigger.name == "my-app-repo-my-branch"
    error_message = "Expected trigger name to be 'my-app-repo-my-branch'."
  }
}

run "cache_is_disabled_by_default" {
  command = plan

  assert {
    condition     = !contains(google_cloudbuild_trigger.trigger.build[0].step[3].args, "--cache-from")
    error_message = "Expected no cache flags by default."
  }
}

run "cache_enabled_adds_registry_cache_flags" {
  command = plan

  variables {
    cache_enabled = true
  }

  assert {
    condition = contains(
      google_cloudbuild_trigger.trigger.build[0].step[3].args,
      "type=registry,ref=us-central1-docker.pkg.dev/mock-infra-project/my-docker-registry/my-app-repo-cache:buildcache"
    )
    error_message = "Expected the build to read from the registry cache."
  }

  assert {
    condition = contains(
      google_cloudbuild_trigger.trigger.build[0].step[3].args,
      "type=registry,ref=us-central1-docker.pkg.dev/mock-infra-project/my-docker-registry/my-app-repo-cache:buildcache,mode=max,image-manifest=true,oci-mediatypes=true"
    )
    error_message = "Expected the build to write to the registry cache."
  }

  assert {
    condition     = google_cloudbuild_trigger.trigger.build[0].step[3].args[length(google_cloudbuild_trigger.trigger.build[0].step[3].args) - 1] == "."
    error_message = "Expected the build context to stay the last argument."
  }
}
