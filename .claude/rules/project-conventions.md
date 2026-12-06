---
paths:
  - "src/**/*.st"
---

# aws-sdk-smalltalk — Project Conventions

This file holds everything **specific to this project**. The other rules
files (`pharo-syntax.md`, `rest-api-patterns.md`, `testing.md`) are generic
and reusable; when starting a new Smalltalk library, copy those and rewrite
only this file.

## Class Prefixes (inconsistent — documented as-is, not fixed)

Unlike a greenfield project, this codebase does **not** use a single
consistent class prefix. Match the existing convention within each package
rather than "correcting" it project-wide:

| Package | Config class | Facade / client / model classes |
|---------|--------------|----------------------------------|
| `AWS-Core` | `AWSConfig` | `AWSClient`, `AWSResponse`, `AWSService`, `AWSException`, `SignatureV4` |
| `AWS-S3` | `AWSS3Config` | `AWSS3` (facade), `S3Client`, `S3Response`, `S3Bucket` (bare `S3` prefix) |
| `AWS-SNS` | `AWSSNSConfig` | `AWSSNS` (facade), `SNSClient`, `SNSResponse`, `SNSPlatformApplication` (bare `SNS` prefix) |
| `AWS-STS` | `AWSSTSConfig` | `STS` (facade — **not** `AWSSTS`), `STSClient`, `STSResponse` |
| `AWS-CloudFront` | `AWSCFConfig` | `CloudFront` (facade — **not** `AWSCloudFront`), `CloudFrontClient`, `CFModel`/`CFPaths`/`CFInvalidationBatch` (`CF` abbreviation) |
| `AWS-DynamoDB` | `AWSDynamoDBConfig` | `DynamoDBRawClient`, `DynamoDBTable`, `DynamoDBOperations` and subclasses, `DynamoDBMapper` (bare `DynamoDB` prefix, no `AWS`) |
| `AWS-Lambda` | `AWSLambdaConfig` | `AWSLambda` (facade) |

The one consistent rule: **config classes are always `AWS<Service>Config`.**
Everything else varies per package — follow the sibling classes already in the
package you're editing.

## Packages

| Package | Role | `requires:` (per `BaselineOfAWS`) |
|---------|------|-------------------------------------|
| `AWS-Core` | Base classes: `AWSClient`, `AWSResponse`, `AWSService`, `AWSConfig`, `AWSException`, `SignatureV4` | (none declared) |
| `AWS-S3` | S3 bucket/object operations, XML responses | `AWS-Core`, `XMLParser` |
| `AWS-SNS` | SNS topics/platform applications, XML responses | `AWS-Core`, `XMLParser` |
| `AWS-DynamoDB` | DynamoDB table/item operations, JSON only | `AWS-Core` |
| `AWS-Lambda` | Lambda function invocation, JSON only | `AWS-Core` |
| `AWS-STS` | Temporary credentials (`assumeRole`, `getSessionToken`), XML responses | `AWS-Core` (runtime also uses `XMLParser` — see "Known baseline gaps" below) |
| `AWS-CloudFront` | CDN invalidations, XML request/response | `AWS-Core` (runtime also uses `XMLParser` — see below) |
| `BaselineOfAWS` | Metacello baseline | — |

Test classes and per-service model/operation classes physically live inside
their parent package's Tonel folder (there is no separate `AWS-Core-Tests`
folder on disk) but are tagged with a suffixed Pharo category, e.g.
`#category: #'AWS-Core-Tests'`, `#category: #'AWS-DynamoDB-Operations'`. New
tests/model classes should follow this same in-folder, suffixed-category
pattern rather than creating a new physical package.

In a package that has such a tag, the other classes carry the `Base` tag
(`#category : #'AWS-S3-Base'`). Pharo's lint rule "Uncategorized class -
missing class tag" (`ReClassNotCategorizedRule`, `make lint`) reports an
untagged class next to tagged ones, and its rationale suggests `Base` when
there is no better name. `AWS-SNS`, `AWS-STS` and `AWS-CloudFront` have no tags
yet; give their classes `Base` when a `Tests` class is added there.

## Protocol / Category Names in Use

In addition to the standard set in `pharo-syntax.md`, the existing code uses
several ad hoc, per-area protocol names — reuse the one matching the class
you're editing rather than inventing a new style:

```
'low-level-api'        AWSClient / DynamoDBRawClient / S3Client / SNSClient / STSClient
'api-putItem' etc.     DynamoDBTable — one protocol per DynamoDB operation
'public-listing'       S3Bucket
'actions'              CloudFront (getInvalidation:, postInvalidation:)
```

Known inconsistencies in the legacy code (do not copy into new code):
`'tests-private'` vs `'test-api-query'` (singular/plural), a typo
`'convencience'` on `AWSClient>>dateTimeString` (correct spelling elsewhere is
`'convenience'`), and one method left in `'as yet unclassified'`
(`AWSSNS>>publishMessage:arn:`). New methods should use a clean, consistently
pluralized `'tests-<area>'` / `'<area>'` protocol name.

## Config Defaults Per Service

All config classes subclass `AWSConfig` (`src/AWS-Core/AWSConfig.class.st`),
a typed wrapper over an `IdentityDictionary`. Key accessors: `accessKeyId`,
`secretKey`, `sessionToken`, `regionName` (default `'ap-northeast-1'` unless
overridden), `serviceName`, `apiVersion`, `hostUrl`, `endpoint` (defaults to
`hostUrl`), `useSSL` (default `true`). `AWSConfig class>>profile:` reads
AWS-CLI-style `~/.aws/config` + `~/.aws/credentials` (see
`docs/authentication.md`). Setting `hostUrl:` clears the cached `endpoint`;
setting `regionName:` clears both `hostUrl` and `endpoint` (they are lazily
recomputed as `<service>.<region>.amazonaws.com` unless explicitly set).

| Config | Default region | serviceName | Notable override |
|--------|-----------------|-------------|-------------------|
| `AWSS3Config` | `ap-northeast-1` | `s3` | `us-east-1` → `s3.amazonaws.com`; other regions → `s3-<region>.amazonaws.com` |
| `AWSLambdaConfig` | (unset) | `lambda` | minimal — only overrides `defaultServiceName` |
| `AWSDynamoDBConfig` | `ap-northeast-1` | `DynamoDB` | `apiVersion: '20120810'`; `developmentDynamoDBSetting` points `default` at DynamoDB Local (`localhost:8000`, `useSSL: false`, sample keys) |
| `AWSSNSConfig` | `eu-west-1` (only non-Tokyo default) | `sns` | — |
| `AWSCFConfig` | `us-east-1` | `cloudfront` | `apiVersion: '2016-09-29'`; `hostUrl` hardcoded to `cloudfront.amazonaws.com` (CloudFront is global) |
| `AWSSTSConfig` | `ap-northeast-1` | `sts` | `apiVersion` instance-side override hardcodes `'2011-06-15'`, ignoring whatever the class-side `defaultSTSSetting` stored via the inherited accessor — known inconsistency, not fixed here |
| `AWSIAMConfig` | — | `iam` | `hostUrl` = `iam.amazonaws.com` (no region in host) |

Each config class caches a class-side singleton in a `default` class-instance
variable, reset via a companion `initialize` class method — tests that need a
fresh config call `AWS<Service>Config initialize` first (see `testing.md`).

## Error Handling

Single exception class `AWSException` (subclass of `Error`), reused by every
service — see `rest-api-patterns.md` for the signalling pattern. There is no
per-service or per-error-code exception hierarchy.

**DynamoDB is the exception.** `DynamoDBTable>>action:` returns the parsed
response JSON and does **not** signal `AWSException` on an error status — a
failed request (e.g. a 400 `ConditionalCheckFailedException`) comes back as the
error JSON, and callers inspect `table response status` themselves. This
diverges from every other service and is a known inconsistency (see below).

## Known DynamoDB limitations

`AWS-DynamoDB` is the oldest package and does not follow all the conventions
the rest of the SDK later settled on. `DynamoDBMapper` has been rewritten
(NeoJSON-based `convert:`/`loadFrom:` with per-value `encodeValue:`/
`decodeValue:`) and now maps `N`, `S`, `BOOL`, `NULL`, `B` (base64), `M`,
`L`, `NS`, `SS`, `BS`, following the official AWS SDKs' list/set/map split
(`Set` <-> NS/SS/BS, other collections <-> `L`, `Dictionary` <-> `M`). Offline
encoding tests are in `DynamoDBMapperTest`, live round-trip tests in
`DynamoDBTableTest`; the user-facing table is in `docs/usage/dynamodb.md`. Still
outstanding (deliberately deferred to their own change):

- `DynamoDBTable>>action:` does not raise `AWSException` on an error status
  (see above) — the biggest remaining inconsistency with the other services.
- `loadFrom:` returns a `Dictionary` keyed by **symbols** while `convert:`
  accepts string or symbol keys — intentional (symbol keys are idiomatic on
  the read side), but worth knowing.
- `DynamoDBQueryOrScanResultEnumerator` only scans (never queries) and exposes
  results through `resultStream contents` rather than a clean iteration
  protocol.

## Authentication

See `docs/authentication.md` for the full picture. Summary: `AWSConfig
profile:` reads `~/.aws/config` + `~/.aws/credentials`; `STS>>assumeRoleRoleArn:roleSessionName:`
and `STS>>getSessionToken` (`src/AWS-STS/STS.class.st`) return parsed XML —
neither call wires the resulting token back into an `AWSConfig`
automatically; the caller must do that manually via `sessionToken:`.

## Known baseline / dependency gaps (documented, not fixed)

- JSON is handled by **NeoJSON** throughout (`NeoJSONReader`/`NeoJSONWriter`),
  required by `AWS-Core` and `AWS-DynamoDB` in `BaselineOfAWS`. The old
  `Json-BackwardCompatibility` baseline and the `String>>convertUTF8`/
  `utf8ToPharo` helpers it needed have been removed — NeoJSON handles UTF-8.
- `AWS-CloudFront` and `AWS-STS` use `XMLWriter`/`XMLDOMParser` at runtime
  (`CFModel`/`CFPaths`/`CFInvalidationBatch`, `STSResponse`) but their
  `BaselineOfAWS` package specs only `requires: #('AWS-Core')`, omitting
  `XMLParser` — unlike `AWS-S3`/`AWS-SNS`, which declare it correctly. Reason
  unknown; likely works today only because `XMLParser` gets loaded
  transitively by another package in the same image.
- `SHA256` and `HMAC` (used by `SignatureV4` and every service's
  `createRequest:...`) belong to the image's own `System-Hashing` package
  (checked on Pharo 14 with `SHA256 package name`). `BaselineOfAWS` therefore
  declares no hashing dependency. It used to declare the smalltalkhub
  `Cryptography` package inside `spec for: #'pharo3.x'`, which never applied
  to the supported Pharo 12–14 images.

## CI Test Scope

The CI workflow (`.github/workflows/ci.yml`) has two jobs. The **`build`** job
runs `.smalltalk.ston`, which restricts testing to the offline unit-test
classes listed in its `#include` (`BaselineOfAWS`'s `Tests` group is
`#('AWS-Core' 'AWS-S3' 'AWS-Lambda' 'AWS-DynamoDB')`, `CI` group is
`#('Tests')`) — offline, on the Pharo 12/13/14 matrix. The **`integration`** job
starts the emulators from `docker-compose.yml`, adds an `/etc/hosts` entry for
the S3 bucket host, and runs `.smalltalk.ci-integration.ston` (loads all
packages, runs the full `AWS.*` suite including the live DynamoDB + floci S3
integration tests). See `testing.md` and `docs/development.md`.

## Documentation Style

- In Japanese text, do not put a space between Japanese characters and Latin
  characters (English words, code, numbers) — e.g. `AWSでは`, `Signature V4`.
- Do not use `→`. Express references with `：` and connections with words like
  `と` / `して`.

## Reference Docs

- Architecture: `docs/architecture.md`
- Local development workflow: `docs/development.md`
- Authentication / credentials: `docs/authentication.md`
- AWS Signature Version 4 (source of truth for `SignatureV4`):
  https://docs.aws.amazon.com/general/latest/gr/signature-version-4.html
