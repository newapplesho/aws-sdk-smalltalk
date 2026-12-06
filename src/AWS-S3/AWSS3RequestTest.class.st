"
I test how AWSS3 builds and signs a request, and — through the shared
AWSService>>signRequest: helper it relies on — the SigV4 date, credential
scope and session-token handling common to every service.

Pure offline unit tests: I inject a fixed config and a pinned amz date-time,
build a request, and assert on the produced headers and Authorization value.
No network is used.
"
Class {
	#name : #AWSS3RequestTest,
	#superclass : #TestCase,
	#category : #'AWS-S3-Tests'
}

{ #category : #fixtures }
AWSS3RequestTest >> s3 [
	| service |
	service := AWSS3 new.
	service awsConfig: (AWSS3Config new
		accessKeyId: 'AKIDEXAMPLE';
		secretKey: 'wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY';
		regionName: 'us-east-1';
		yourself).
	service amzDatePrintString: '20110909T233600Z'.
	^ service
]

{ #category : #fixtures }
AWSS3RequestTest >> bucketWithStub: aStub [
	"A bucket whose service sends through aStub instead of the network."
	| service |
	service := self s3.
	service client httpClient: aStub.
	^ (S3Bucket named: 'my-bucket')
		service: service;
		yourself
]

{ #category : #fixtures }
AWSS3RequestTest >> okStub [
	^ AWSHttpClientStub new
		cannedResponse: (ZnResponse ok: (ZnEntity text: 'ok'));
		yourself
]

{ #category : #'tests-object-key' }
AWSS3RequestTest >> testAtKeyPutObjectEncodesHashInKey [
	| stub |
	stub := self okStub.
	(self bucketWithStub: stub) atKey: 'dir/a#b.txt' putObject: 'body'.
	self
		assert: stub recordedUrl asString
		equals: 'https://my-bucket.s3.amazonaws.com/dir/a%23b.txt'.
	self assert: stub recordedUrl fragment isNil.
]

{ #category : #'tests-object-key' }
AWSS3RequestTest >> testDeleteObjectKeyCannotAddVersionIdQuery [
	| stub |
	stub := self okStub.
	(self bucketWithStub: stub) deleteObject: 'x?versionId=1'.
	self assert: stub recordedUrl query isEmptyOrNil.
	self
		assert: stub recordedUrl asString
		equals: 'https://my-bucket.s3.amazonaws.com/x%3FversionId=1'.
]

{ #category : #'tests-object-key' }
AWSS3RequestTest >> testGetBucketPrefixKeepsPrefixAsOneQueryValue [
	| stub query |
	stub := self okStub.
	(self bucketWithStub: stub) getBucketPrefix: 'a&max-keys=1'.
	query := stub recordedUrl query.
	self assert: query keys asArray equals: #( 'prefix' ).
	self assert: (query at: 'prefix') equals: 'a&max-keys=1'.
]

{ #category : #'tests-object-key' }
AWSS3RequestTest >> testGetObjectKeyCannotSelectSubresource [
	"A key such as '?policy=' must address an object, not the bucket's
	 policy subresource, in both the URL sent and the signed request."
	| stub canonicalLines |
	stub := self okStub.
	(self bucketWithStub: stub) getObject: '?policy='.
	self assert: stub recordedUrl query isEmptyOrNil.
	self
		assert: stub recordedUrl asString
		equals: 'https://my-bucket.s3.amazonaws.com/%3Fpolicy='.
	canonicalLines := (SignatureV4 new
		createCanonicalRequest: stub recordedRequest
		andOption: nil) lines.
	self assert: (canonicalLines at: 2) equals: '/%3Fpolicy%3D'.
	self assert: (canonicalLines at: 3) equals: ''.
]

{ #category : #'tests-object-key' }
AWSS3RequestTest >> testGetObjectTakesPercentSignLiterally [
	| stub |
	stub := self okStub.
	(self bucketWithStub: stub) getObject: 'a%20b'.
	self
		assert: stub recordedUrl asString
		equals: 'https://my-bucket.s3.amazonaws.com/a%2520b'.
]

{ #category : #'tests-signing' }
AWSS3RequestTest >> testCreateRequestSetsSignedDateAndAuthorization [
	| request auth |
	request := self s3 createRequest: 'hello' url: '/' method: #PUT.
	self assert: (request headers at: 'x-amz-date') equals: '20110909T233600Z'.
	auth := request headers at: 'Authorization'.
	self assert: (auth beginsWith:
		'AWS4-HMAC-SHA256 Credential=AKIDEXAMPLE/20110909/us-east-1/s3/aws4_request').
	self assert: (auth includesSubstring: ';host;').
]

{ #category : #'tests-signing' }
AWSS3RequestTest >> testCreateRequestSetsPayloadHash [
	| request |
	request := self s3 createRequest: 'hello' url: '/' method: #PUT.
	self
		assert: (request headers at: 'x-amz-content-sha256')
		equals: (SHA256 new hashMessage: 'hello') hex.
]

{ #category : #'tests-signing' }
AWSS3RequestTest >> testCreateRequestWithBucketNameSetsVirtualHostedHost [
	| request |
	request := self s3 createRequest: 'x' url: '/' method: #PUT andBucketName: 'my-bucket'.
	self assert: (request headers at: 'host') equals: 'my-bucket.s3.amazonaws.com'.
]

{ #category : #'tests-session-token' }
AWSS3RequestTest >> testNoSessionTokenOmitsSecurityTokenHeader [
	| request |
	request := self s3 createRequest: 'hello' url: '/' method: #PUT.
	self assert: (request headers at: 'X-Amz-Security-Token' ifAbsent: [ nil ]) isNil.
	self deny: ((request headers at: 'Authorization')
		includesSubstring: 'x-amz-security-token').
]

{ #category : #'tests-session-token' }
AWSS3RequestTest >> testSessionTokenAddsSignedSecurityTokenHeader [
	| service request |
	service := self s3.
	service awsConfig sessionToken: 'session-token-xyz'.
	request := service createRequest: 'hello' url: '/' method: #PUT.
	self assert: (request headers at: 'X-Amz-Security-Token') equals: 'session-token-xyz'.
	self assert: ((request headers at: 'Authorization')
		includesSubstring: 'x-amz-security-token').
]

{ #category : #'tests-config' }
AWSS3RequestTest >> testAwsConfigReplacesCachedClient [
	| service newConfig |
	service := self s3.
	service client.
	newConfig := AWSS3Config new
		accessKeyId: 'AKIDOTHER';
		secretKey: 'other';
		regionName: 'us-east-1';
		yourself.
	service awsConfig: newConfig.
	self assert: service awsConfig identicalTo: newConfig.
	self assert: service client awsConfig identicalTo: newConfig
]
