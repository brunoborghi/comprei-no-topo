# Deployment and Release

## ADDED Requirement: Pull request validation

The repository MUST validate all application and Worker deliverables on pull requests before they can be considered ready to merge.

### Scenario: A pull request changes application or Worker code

- GIVEN a pull request changes Flutter, Worker, or release-build files
- WHEN GitHub Actions runs the validation workflow
- THEN Flutter analysis, Flutter tests, Web build, Android APK build, Android App Bundle build, Worker tests, and CVM extractor self-test MUST run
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

## ADDED Requirement: Android GitHub Releases

The repository MUST publish traceable signed Android APK artifacts through GitHub Releases as the initial distribution channel.

### Scenario: A version tag is pushed

- GIVEN a tag matching the approved `vX.Y.Z` pattern is pushed
- WHEN the Android release workflow completes successfully
- THEN signed APKs for the supported ABIs MUST be attached to a GitHub Release
- AND SHA-256 checksums and source commit metadata MUST be included.

## ADDED Requirement: Google Play readiness

The repository MUST be prepared for a future Google Play release while keeping store submission disabled until separately approved.

### Scenario: Android CI builds a release candidate

- GIVEN the Android validation workflow runs
- WHEN release artifacts are built
- THEN it MUST generate and validate an Android App Bundle (AAB)
- AND release signing material MUST be supplied through protected CI secrets/environment, never committed to Git.

### Scenario: Play Store publication is not yet authorized

- GIVEN Google Play integration or publishing credentials are configured
- AND the user has not explicitly approved a store submission
- WHEN CI or a release workflow runs
- THEN no upload or rollout to a Google Play track MUST occur.

## ADDED Requirement: Google Play individual developer account prerequisites

The future Google Play onboarding plan MUST assume an individual/personal developer account, because the user does not currently have a Play Console account and selected the individual route.

### Scenario: Play Console account has not yet been created

- GIVEN the user has no Google Play Console account
- AND the intended account type is individual/personal
- WHEN Google Play readiness work is planned
- THEN account creation and identity verification prerequisites MUST be documented as pending
- AND no Play Console registration, app listing, or store submission MUST be initiated without explicit user authorization.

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
