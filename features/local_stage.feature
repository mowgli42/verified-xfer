Feature: Verified stage
  Operators copy files from source_dir to staging_dir with checksum proof.
  From openspec/specs/file-staging/spec.md — Requirement: Verified stage.

  @functional
  Scenario: Successful stage
    Given a valid config with backend local and a non-empty source_dir
    When the operator runs stage
    Then each file appears under staging_dir
    And the run log includes TRANSFER and VERIFY lines for every file
    And the exit code is 0