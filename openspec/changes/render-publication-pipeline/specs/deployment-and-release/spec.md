# Deployment and Release

## ADDED Requirement: Pull request validation

The repository MUST validate all application and Worker deliverables on pull requests before they can be considered ready to merge.

### Scenario: A pull request changes application or Worker code

- GIVEN a pull request changes Flutter, Worker, or release-build files
- WHEN GitHub Actions runs the validation workflow
- THEN Flutter analysis, Flutter tests, Web build, Android APK build, Worker tests, and CVM extractor self-test MUST run
- AND no production deployment MUST be triggered by the pull request.

## ADDED Requirement: Web publication

The Web application MUST be published as static assets to the approved Render Static Site only after the required validation workflow succeeds.

### Scenario: Main branch passes validation

- GIVEN a commit is pushed to the approved production branch
- AND all required validation checks pass
- WHEN the publication job runs
- THEN GitHub Actions MUST trigger the Render deployment through a secret deploy hook
- AND the Render service MUST NOT independently auto-deploy commits before validation.

## ADDED Requirement: Worker publication

The Cloudflare Worker MUST be deployed independently from the Web static site and only after its tests and required data-generation checks succeed.

### Scenario: Required Cloudflare secrets are absent

- GIVEN a Worker deployment is requested
- AND one or more required Cloudflare secrets are absent
- WHEN the deployment workflow runs
- THEN the job MUST fail visibly
- AND MUST NOT report a successful deployment.

## ADDED Requirement: Android release artifacts

The repository MUST produce traceable Android APK artifacts for versioned releases.

### Scenario: A version tag is pushed

- GIVEN a tag matching the repository's approved version pattern is pushed
- WHEN the release workflow completes successfully
- THEN APKs for the supported ABIs MUST be attached to a GitHub Release
- AND each artifact MUST be traceable to the tagged commit.

## ADDED Requirement: Portfolio privacy during publication

Build and publication workflows MUST NOT transmit or persist a user's real portfolio snapshot or other personal financial data.

### Scenario: CI and deployment execute

- GIVEN a workflow builds or publishes the application
- WHEN it processes repository files and build artifacts
- THEN it MUST use only the fictional demo snapshot committed in the repository
- AND MUST NOT upload local snapshots, exported portfolio JSON, positions, trades, balances, or personal financial records.
