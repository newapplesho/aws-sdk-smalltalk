# Roadmap

Checked items are implemented and covered by tests in `src/` (offline unit tests,
or integration tests against the local emulators in `docker-compose.yml`).
Unchecked items are not done yet, or are implemented but have no tests yet
(marked *untested*). Contributions and feature requests are welcome — please
open an issue.

## Core
- [x] Sign every request with a hand-rolled
      [Signature Version 4](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_sigv4.html)
      implementation (`SignatureV4`), checked against the examples in the AWS
      documentation.
- [x] Temporary credentials: a config with a session token adds a signed
      `X-Amz-Security-Token` header.
- [x] Inject an HTTP client into `AWSClient` (`httpClient:`), so requests can be
      tested offline (`AWSHttpClientStub`).
- [x] Pharo 12, 13 and 14, tested in CI.
- [ ] Load credentials from `~/.aws/config` and `~/.aws/credentials`
      (`AWSConfig profile:`, `AWSService profile:`) — *untested*.
- [ ] Signal errors per service or error code; today every service signals the
      same `AWSException`.
- [ ] Declare `XMLParser` for `AWS-STS` and `AWS-CloudFront` in `BaselineOfAWS`.
      They use `XMLDOMParser` / `XMLWriter`, but loading either package alone
      without `metacello.lock.st` does not load them.

## S3
- [x] Create, list and delete buckets (`AWSS3`), against the floci emulator.
- [x] Virtual-hosted-style bucket addressing.
- [ ] Put, get and delete objects, and list objects by prefix (`S3Bucket`) —
      *untested*. Keys are joined to the URL without percent-encoding, so `?` and
      `#` in a key change the request; fixed with tests in
      [#45](https://github.com/newapplesho/aws-sdk-smalltalk/pull/45).
- [ ] Check signing of keys with reserved characters such as `=` and `+` against
      real AWS; the tests use the floci emulator only.
- [ ] Return objects instead of the parsed XML from listings
      ([#14](https://github.com/newapplesho/aws-sdk-smalltalk/issues/14)).
- [ ] Presigned object URLs from `S3Bucket`. `SignatureV4` can already build
      one (`creatPreSignedUrlToRequest:config:dateTime:option:`).

## DynamoDB
- [x] Put, get and delete items, describe tables and list tables
      (`DynamoDBTable`), against DynamoDB Local.
- [x] Query with a key condition expression and bindings, and scan.
- [x] Conditional put with a condition expression.
- [x] Map Smalltalk values to DynamoDB types and back (`DynamoDBMapper`): `N`,
      `S`, `BOOL`, `NULL`, `B`, `M`, `L`, `NS`, `SS`. `BS` is mapped too, but
      untested.
- [ ] Signal `AWSException` on an error status, like the other services;
      `DynamoDBTable>>action:` returns the error JSON instead.
- [ ] Query (not only scan) through `DynamoDBQueryOrScanResultEnumerator`, and
      iterate its results without `resultStream contents`.

## Lambda
- [x] Build signed Lambda requests, including the session token.
- [ ] Invoke a function with a payload (`AWSLambda>>invokeLambda:withPayload:`) —
      *untested*.

## SNS
- [ ] Publish a message (`AWSSNS>>publishMessage:arn:`) — *untested*.
- [ ] Platform applications and endpoints (`AWSSNS`): list applications, get
      their attributes, list and create endpoints, set endpoint attributes —
      *untested*.
- [ ] `createPlatformEndpoint:` ignores its argument and sends a hard-coded
      `PlatformApplicationArn` and `Token`; `createPlatformEndpoint:inApplication:`
      uses its arguments.

## STS
- [ ] `assumeRoleRoleArn:roleSessionName:` and `getSessionToken` — *untested*.
      Query values are not percent-encoded; fixed in
      [#45](https://github.com/newapplesho/aws-sdk-smalltalk/pull/45).
- [ ] Apply the returned credentials to an `AWSConfig`; today the caller copies
      the token with `sessionToken:` (see `docs/authentication.md`).

## CloudFront
- [ ] Create, get and list invalidations (`CloudFront`) — *untested*.

## Project
- [ ] Load `AWS-SNS`, `AWS-STS` and `AWS-CloudFront` in the `Tests` group of
      `BaselineOfAWS`, so the CI `build` job covers their tests once they exist.
- [ ] A lint step (`make lint`) with Pharo's lint rules (Renraku), like
      [duckdb-smalltalk](https://github.com/newapplesho/duckdb-smalltalk)'s
      `scripts/lint.st`. A first run on Pharo 14 reports 103 findings, mostly
      missing class comments and class tags.
