# Roadmap

Known work, grouped by area. Each item points to the source or document that
shows the current state. The order within a group is not a priority.

The pull request that finishes an item checks it (`- [x]`) and links itself at
the end of the item. Checked items stay in the list as a record of what was
done.

## Security and correctness

- [ ] **S3 object keys and STS query values are not percent-encoded.** A key such
  as `'?policy='` turns an object request into a bucket-subresource request.
  In progress in
  [#45](https://github.com/newapplesho/aws-sdk-smalltalk/pull/45).
- [ ] **Signing of S3 keys with reserved characters is not checked against real
  AWS.** For a key containing `=` or `+`, the URL that is sent keeps the
  character, while the canonical URI that is signed encodes it (`%3D`, `%2B`).
  The local tests use the floci emulator only.
- [ ] **`AWSSNS>>createPlatformEndpoint:` ignores its argument.** It sends a
  hard-coded `PlatformApplicationArn` and `Token` instead
  (`src/AWS-SNS/AWSSNS.class.st`). `createPlatformEndpoint:inApplication:`
  uses its arguments.
- [ ] **`DynamoDBTable>>action:` does not signal `AWSException` on an error
  status**, unlike every other service. Callers have to check
  `table response status` themselves. See "Known DynamoDB limitations" in
  `.claude/rules/project-conventions.md`.

## Dependencies

- [ ] **`AWS-CloudFront` and `AWS-STS` do not declare `XMLParser`** in
  `BaselineOfAWS`, although they use `XMLWriter`/`XMLDOMParser` at runtime.
  `AWS-S3` and `AWS-SNS` declare it. See "Known baseline / dependency gaps" in
  `docs/architecture.md`.

## Tests

- [ ] **`AWS-SNS`, `AWS-STS` and `AWS-CloudFront` have no tests**, and they are not
  in the `Tests` group of `BaselineOfAWS`, so the CI `build` job does not load
  them. Offline request tests in the style of `AWSS3RequestTest` (through
  `AWSHttpClientStub`) would cover them without an AWS account.

## Code quality

- [ ] **Add a lint step.** Pharo's lint rules (Renraku) report 103 findings on
  Pharo 14 when run with the script from
  [duckdb-smalltalk](https://github.com/newapplesho/duckdb-smalltalk)
  (`scripts/lint.st`, adapted to `project := 'AWS'`). Most are missing class
  comments (41) and missing class tags (19). 12 are "Test class not in a
  package with name ending with '-Tests'", which conflicts with this project's
  rule of keeping tests in the service package (`.claude/rules/testing.md`).

## API

- [ ] **Return S3 objects instead of XML from listings**
  ([#14](https://github.com/newapplesho/aws-sdk-smalltalk/issues/14)).
  `S3Bucket>>listObjects` returns the parsed XML document.
- [ ] **STS credentials are not applied to a config automatically.**
  `assumeRoleRoleArn:roleSessionName:` and `getSessionToken` return parsed XML;
  the caller copies the token into an `AWSConfig` with `sessionToken:`. See
  `docs/authentication.md`.
- [ ] **`DynamoDBQueryOrScanResultEnumerator` only scans**, never queries, and
  exposes results through `resultStream contents` rather than an iteration
  protocol. See "Known DynamoDB limitations" in
  `.claude/rules/project-conventions.md`.
