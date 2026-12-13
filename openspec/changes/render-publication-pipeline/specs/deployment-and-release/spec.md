# Deployment and Release

## ADDED Requirement: Pull request validation

The repository MUST validate all application and Worker deliverables on pull requests before they can be considered ready to merge.

### Scenario: A pull request changes application or Worker code

- GIVEN a pull request changes Flutter, Worker, or release-build files
- WHEN GitHub Actions runs the validation workflow
- THEN Flutter analysis, Flutter tests, Web build, Android APK build, Worker tests, and CVM extractor self-test MUST run
- AND no production deployment MUST be triggered by the pull request.

## ADDED Requirement: Web publication

The Web application MUST be published as static assets to an independent Render Static Site in the AIS Render workspace, at the approved custom hostname `compreinotopo.borghi.dev.br`, only after the required validation workflow succeeds.

### Scenario: Main branch passes validation

- GIVEN a commit is pushed to the approved production branch
- AND all required validation checks pass
- WHEN the publication job runs
- THEN GitHub Actions MUST trigger the Render deployment through a secret deploy hook
- AND the Render service MUST NOT independently auto-deploy commits before validation.

### Scenario: Custom domain is configured

- GIVEN the DNS provider and required DNS access have been confirmed
- WHEN `compreinotopo.borghi.dev.br` is configured as the Render custom domain
- THEN HTTPS MUST be enabled and the DNS instructions MUST be followed
- AND no existing AIS domain or service MUST be modified.

## ADDED Requirement: Worker publication

The Cloudflare Worker MUST be deployed independently from the Web static site and only after its tests and required data-generation checks succeed.

### Scenario: Required Cloudflare secrets are absent

- GIVEN a Worker deployment is requested
- AND one or more required Cloudflare secrets are absent
- WHEN the deployment workflow runs
- THEN the job MUST fail visibly
- AND MUST NOT report a successful deployment.

## ADDED Requirement: Android release artifacts

The repository MUST produce traceable Android APK artifacts for versioned releases, according to the distribution policy approved by the user.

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

## ADDED Requirement: Future wallet evolution is separately specified

The current release pipeline MUST preserve local-only wallet behavior. Any later change to wallet persistence, synchronization, backup, recovery, or remote storage MUST be proposed and approved as a separate OpenSpec change.

### Scenario: A future wallet architecture change is proposed

- GIVEN a future feature changes where or how portfolio data is stored
- WHEN its implementation is planned
- THEN the proposal MUST document data ownership, privacy, encryption, backup, recovery, migration, and failure modes
- AND MUST NOT be inferred from approval of the current hosting pipeline.
