---
title: What's Covered
description: The concerns this template already handles, what it does about each one, and the test that proves it. Ends with what was decided against and what isn't covered
keywords: whats covered checklist features security tenancy isolation accessibility sqlite backups uploads email deployment proof tested not tested gaps decided against evaluate
---

# What's Covered

Use this page to see what the template already handles before you build it
yourself. Each line names a concern, says what the app does about it, and gives
the test to open if you want proof. The concern links to the section that
explains it.

The list is a selection, not every test in the suite. "Not tested" means the
app does what the line says, or leaves it to you, and no test checks it.

## Security

- **[Guessing a password](/docs/developer/security#account-locking).** Five
  wrong passwords lock the account for an hour. Two attempts at the same moment
  can't both slip under the limit.
  Test: `spec/models/user/password_spec.rb`
- **[A password from a known
  breach](/docs/developer/security#password-security).** It is refused. If the
  checking service is down, sign-up still works.
  Test: `spec/models/user/password_spec.rb`
- **[Finding out who has an
  account](/docs/developer/security#magic-link-tokens).** Asking for a sign-in
  link gives the same answer whether or not the address has an account.
  Test: `spec/requests/magic_links_spec.rb`
- **[Flooding someone with sign-in
  emails](/docs/developer/security#per-recipient-email-throttle).** Each
  address has its own limit, whoever is asking.
  Test: `spec/requests/magic_link_recipient_throttle_spec.rb`
- **[Sending invitations in
  bulk](/docs/developer/security#invitation-submissions-are-limited).** Each
  person can send ten invitation forms in three minutes.
  Test: `spec/requests/invitation_sending_limit_spec.rb`
- **[A session that never ends](/docs/developer/security#session-lifetime).**
  Sessions expire. An expired or revoked one is sent to sign in, and told why.
  Test: `spec/requests/session_lifecycle_spec.rb`
- **[A form sent from another
  site](/docs/developer/security#cross-site-request-forgery).** The app checks
  where the browser says a request came from, and refuses other sites.
  Test: `spec/requests/csrf_protection_spec.rb`
- **[A script injected into a
  page](/docs/developer/security#content-security-policy).** The browser is
  told to run only the app's own scripts. A browser test fails if its page
  breaks that policy.
  Tests: `spec/requests/content_security_policy_spec.rb`,
  `spec/support/csp_violation_capture.rb`
- **[Personal data in a stolen
  database](/docs/developer/security#personal-data-at-rest).** Names, email
  addresses and invitation tokens are stored encrypted.
  Tests: `spec/models/personal_data_encryption_spec.rb`,
  `spec/models/invitation_token_at_rest_spec.rb`
- **[Personal data in the
  logs](/docs/developer/security#personal-data-at-rest).** Names, document
  text, invitation notes and upload file names are left out.
  Test: `spec/initializers/filter_parameter_logging_spec.rb`
- **[Rewriting the activity
  history](/docs/developer/security#activity-tracking).** A saved row can't be
  changed or deleted from app code, apart from a reviewed list of two places.
  Tests: `spec/code_smells/activity_log_immutability_spec.rb`,
  `spec/models/activity_log_spec.rb`
- **[A gem or script with a known security
  hole](/docs/developer/checks-on-github#on-every-push-and-pull-request).**
  Advisories are checked on every pull request.
  Test: `.github/workflows/ci.yml`

## Workspaces

- **[Loading another workspace's
  record](/docs/developer/extending#3-controller--scope-through-the-workspace-and-authorize).**
  Controllers load records through the workspace. A direct `Project.find` in a
  controller, helper or view fails the suite.
  Test: `spec/code_smells/no_unscoped_tenant_loads_spec.rb`
- **[Permission in one workspace used on
  another](/docs/developer/extending#4-authorize-with-a-pundit-policy).** An
  owner's rights stop at their own workspace, even if a record from another one
  is loaded by mistake.
  Test: `spec/policies/cross_workspace_authorization_spec.rb`
- **[An action that forgot to check
  permission](/docs/developer/architecture#authorization).** Each action that
  changes something must call `authorize` or be on a reviewed list.
  Test: `spec/code_smells/mutating_actions_are_authorized_spec.rb`
- **[A workspace with no
  owner](/docs/developer/architecture#concurrency-sqlites-single-writer-as-a-race-safety-net).**
  The last owner can't be removed or given a lower role.
  Tests: `spec/models/membership_spec.rb`,
  `spec/requests/workspaces/members_spec.rb`
- **[Two people taking the last
  seat](/docs/developer/architecture#concurrency-sqlites-single-writer-as-a-race-safety-net).**
  The member limit is checked again after the row is written, and the second
  one is undone.
  Test: `spec/models/membership_spec.rb`
- **[Who can open the operations
  area](/docs/developer/operations#how-it-stays-safe).** Operators only, after
  they confirm who they are again. Anyone else who is signed in gets "not
  found".
  Test: `spec/requests/operations/area_spec.rb`

## Accessibility

- **[Pages that fail WCAG 2.2
  AAA](/docs/developer/accessibility#how-the-gate-runs).** The page each
  browser test ends on is checked by axe in light and dark. No single test can
  opt out.
  Tests: `spec/code_smells/axe_teardown_audit_is_always_on_spec.rb`,
  `spec/system/accessibility/axe_gate_coverage_spec.rb`
- **[Emails that are hard to
  read](/docs/developer/accessibility#what-the-gate-does-and-does-not-cover).**
  The email templates get the same check, in one theme.
  Test: `spec/system/mailers_axe_spec.rb`
- **[Dialogs without a
  mouse](/docs/developer/accessibility#writing-aaa-compliant-code).** Escape
  closes a dialog, and the focus goes back to the button that opened it.
  Test: `spec/system/modal_spec.rb`
- **[Focus after moving to a new
  page](/docs/developer/accessibility#writing-aaa-compliant-code).** The focus
  moves to the main content, and the first Tab on a page reaches a skip link.
  Tests: `spec/system/accessibility/post_navigation_focus_spec.rb`,
  `spec/system/accessibility/skip_link_spec.rb`
- **[Movement that makes people
  ill](/docs/developer/accessibility#writing-aaa-compliant-code).** Movement in
  the interface stops for people who turn on Reduce Motion, apart from a
  reviewed list.
  Test: `spec/code_smells/motion_respects_reduced_motion_spec.rb`
- **[A real screen
  reader](/docs/developer/accessibility#the-manual-screen-reader-pass).** There
  is a written procedure to follow by hand.
  Not tested.

## Database and background jobs

- **[Readers waiting for a
  writer](/docs/developer/architecture#concurrency-sqlites-single-writer-as-a-race-safety-net).**
  SQLite runs in WAL mode, so reading carries on during a write. A second
  writer waits up to five seconds.
  Test: `spec/config/sqlite_pragmas_spec.rb`
- **[A page that runs one query for each
  row](/docs/developer/testing#bullet-safelists-live-in-one-file).** Bullet
  fails a test that loads records one at a time.
  Test: `spec/config/bullet_spec.rb`
- **[Migrations that no longer run from
  zero](/docs/developer/before-you-push#run-the-specs-your-change-can-break).**
  The whole history runs on an empty database and must match the schema file.
  Test: `spec/migrations/fresh_database_migration_spec.rb`
- **[Deleted records that stay
  forever](/docs/developer/architecture#deletion).** Deleted documents,
  projects and workspaces are removed for good after 30 days, with their files.
  You can change the number.
  Test: `spec/jobs/purge_deleted_records_job_spec.rb`
- **[A long video holding up the
  email](/docs/developer/background-jobs#why-stored-files-have-workers-of-their-own).**
  Files are processed by workers of their own.
  Test: `spec/config/queue_yml_spec.rb`
- **[Losing what someone
  typed](/docs/developer/form-drafts#refreshes-while-someone-types).** A page
  that refreshes keeps the words in a form. Leaving the page keeps an encrypted
  draft in the browser, on forms that opt in.
  Tests: `spec/system/workspaces/refresh_while_typing_spec.rb`,
  `spec/system/form_drafts/round_trip_spec.rb`
- **[A notification lost in a
  crash](/docs/developer/notifications#dispatch-reliability).** A job finds
  notifications that were saved and never sent out, and queues them again.
  Test: `spec/jobs/notification_dispatch_reconcile_job_spec.rb`

## Files

- **[A photo that says where it was
  taken](/docs/developer/files-security#what-can-go-wrong).** Readers get a
  clean copy without the location.
  Tests: `spec/models/stored_file/cleaning_spec.rb`,
  `spec/models/stored_file/video_cleaning_spec.rb`
- **[A PDF that runs a
  script](/docs/developer/files-security#what-can-go-wrong).** Scripts,
  automatic actions and attachments are dropped.
  Test: `spec/models/stored_file/pdf_cleaning_spec.rb`
- **[Opening a file from another
  workspace](/docs/developer/files-security#the-record-and-who-may-see-a-file).**
  The address alone opens nothing. The record that holds the file decides who
  sees it.
  Test: `spec/requests/stored_files/serving_cross_workspace_spec.rb`
- **[A file that runs in the reader's
  browser](/docs/developer/files-security#serving).** Files are sent in a
  sandbox, and the original is only ever a download.
  Test: `spec/requests/stored_files/serving_headers_spec.rb`
- **[Someone reading the file
  storage](/docs/developer/files-security#sealed-originals).** Originals are
  encrypted. The clean copies are not.
  Tests: `spec/code_smells/uploads_are_sealed_spec.rb`,
  `spec/models/stored_file/original_spec.rb`
- **[One workspace filling the
  disk](/docs/developer/files-setup#limit-how-much-is-stored).** Each
  workspace can keep 10 GB. You can change the number.
  Test: `spec/models/workspace/storage_spec.rb`
- **[A video site tracking readers](/docs/developer/embeds#the-player).**
  The reader's browser contacts the video site only once they open the player.
  Test: `spec/system/documents/embed_spec.rb`
- **[Viruses in
  uploads](/docs/developer/files-security#what-is-not-protected).** Nothing
  scans for them.
  Not tested.

## Email

- **[A mail server that is down](/docs/developer/email-delivery#smtp-setup).**
  The email is tried again, unless the server may already have accepted it.
  Test: `spec/jobs/mail_delivery_retries_spec.rb`
- **[Too many notification
  emails](/docs/developer/notifications#digestmailerjob).** People can have
  them collected into one email. Security notices stay out of it.
  Test: `spec/jobs/digest_mailer_job_spec.rb`
- **[Landing in the spam
  folder](/docs/developer/deployment#domain-authentication-whichever-provider).**
  The guide lists the domain records to set up with your provider.
  Not tested.

## Deployment

- **[Deploying with a setting
  missing](/docs/developer/deployment#production-preflight).** A check before
  the deploy lists every problem it finds at once, and refuses.
  Test: `spec/lib/deploy_check_spec.rb`
- **[A new setting nobody wrote
  down](/docs/developer/required-production-config#step-4-production-secrets-and-mail).**
  A setting the code reads and the list of settings leaves out fails the suite.
  Test: `spec/code_smells/required_production_config_is_complete_spec.rb`
- **[A password saved in the deploy
  files](/docs/developer/deployment#3-set-secrets).** Kamal's secrets files may
  hold only references.
  Test: `spec/code_smells/kamal_secrets_hold_no_literals_spec.rb`
- **[Losing the server](/docs/developer/backups#start-with-a-folder).** One
  backup a day holds the database and the uploads. A folder on the same server
  doesn't survive losing it, and the app warns you.
  Tests: `spec/models/database_backup_spec.rb`,
  `spec/jobs/database_backup_job_spec.rb`
- **[A backup that won't restore](/docs/developer/backups#restore).** A damaged
  backup is refused before it replaces anything.
  Test: `spec/models/database_backup_spec.rb`
- **[Security holes in the server
  image](/docs/developer/checks-on-github#scheduled-checks).** The image is
  scanned every week, and when a pull request changes what goes into it.
  Test: `.github/workflows/image_scan.yml`
- **[Bringing in the template's
  updates](/docs/developer/forking#pull-upstream-updates).** `bin/sync` merges
  new releases into your app, keeps your changelog, and stops on a conflict.
  Test: `spec/bin/sync_spec.rb`

## Testing

- **[Broken HTML in a
  template](/docs/developer/architecture#rails-comes-from-a-pinned-commit).**
  The HTML templates are compiled, and an unclosed tag fails the suite.
  Test: `spec/code_smells/templates_compile_through_herb_spec.rb`
- **[Words with no translation](/docs/developer/i18n#the-two-gates).** Missing
  and unused translations fail the suite.
  Test: `spec/i18n_spec.rb`
- **[A Delete button aimed at the wrong
  record](/docs/developer/testing#destroy-requests-name-their-target).** Each
  delete request names what it deletes, and asks first if it deletes a record.
  Test: `spec/code_smells/destroy_requests_name_their_target_spec.rb`
- **[Docs that name a missing
  file](/docs/developer/conventions#docs-index-their-code).** A path or a link
  in these pages that leads nowhere fails the suite.
  Tests: `spec/docs/cited_paths_resolve_spec.rb`,
  `spec/docs/internal_links_resolve_spec.rb`

## What we decided against

- **Filtering every query by workspace automatically.** A hidden filter changes
  queries far from the line that set it. You scope each query yourself, and a
  test watches for the ones you forget.
  [How to scope a model](/docs/developer/extending#2-decide-how-it-is-tenant-scoped)
- **A second web server.** The database is a SQLite file on one server. A
  second server would have its own file, not a copy of this one.
  [The SQLite constraint](/docs/developer/deployment#the-sqlite-on-rails-constraint)
- **SQLite's own `busy_timeout` setting.** Rails already waits up to five
  seconds for the database. Adding the setting replaces that wait, so leave it
  out. The comment in `config/database.yml` says more.
- **Devise, React and a JavaScript bundler.** The app uses what comes with
  Rails. [The stack](/docs/developer/architecture#the-stack)
- **An API for other programs.** What a program may do depends on your app, so
  the template has a guide and no code.
  [Machine clients](/docs/developer/machine-clients)
- **Blocking addresses across the whole app.** Limits sit on the actions that
  need them. The security page shows how to add Rack::Attack.
  [Rack::Attack](/docs/developer/security#rackattack-ip-level-rate-limiting)

## What isn't covered

- **Real screen readers.** The checks read the page's code, which is not the
  same as listening to it.
- **Real phones and tablets.** The browser tests run in Chrome on a computer,
  at phone sizes too.
- **Windows high contrast.** One control, the switch, is tested with it on.
- **Another workspace's record, page by page.** The rules above are tested.
  No test asks every page for a record that belongs to another workspace.
- **Backups up to the minute.** You can lose what was saved since the last
  backup, a day by default.
  [How much you can lose](/docs/developer/backups#start-with-a-folder)
- **A job that waits too long for the database.** After five seconds most jobs
  fail, and stay in the job dashboard until someone retries them.
- **Links that carry a token, in the server's logs.** The address of a sign-in
  link or an invitation is written there. Decide again if you send your logs to
  another service.
  [Why it was accepted](/docs/developer/security#bearer-tokens-in-request-logs)
- **Addresses your users give the app to fetch.** The
  template only contacts sites named in its code. Add the protection first if
  you build webhooks or link previews.
  [Outbound requests](/docs/developer/security#outbound-requests-ssrf)
