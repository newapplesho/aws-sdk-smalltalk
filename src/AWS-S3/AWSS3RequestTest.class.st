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

{ #category : #fixtures }
AWSS3RequestTest >> listingStub [
	"A ListObjects response with two objects, as the floci emulator sends it."
	^ AWSHttpClientStub new
		cannedResponse: (self xmlResponse: '<?xml version="1.0" encoding="UTF-8"?>'
			, '<ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">'
			, '<Name>my-bucket</Name><Prefix/><MaxKeys>1000</MaxKeys>'
			, '<IsTruncated>false</IsTruncated>'
			, '<Contents><Key>a%2Fsample.txt</Key>'
			, '<LastModified>2026-12-06T04:29:07Z</LastModified>'
			, '<ETag>"5eb63bbbe01eeed093cb22bb8f5acdc3"</ETag>'
			, '<Size>11</Size><StorageClass>STANDARD</StorageClass></Contents>'
			, '<Contents><Key>b.txt</Key>'
			, '<LastModified>2026-12-06T04:29:08Z</LastModified>'
			, '<ETag>"9dd4e461268c8034f5c8564e155c67a6"</ETag>'
			, '<Size>1</Size><StorageClass>STANDARD</StorageClass></Contents>'
			, '<EncodingType>url</EncodingType><Marker/></ListBucketResult>');
		yourself
]

{ #category : #fixtures }
AWSS3RequestTest >> pageWithKeys: keys truncated: aBoolean [
	"A ListObjects page holding keys, percent-encoded as with encoding-type=url."
	^ self xmlResponse: (String streamContents: [ :out |
		out
			nextPutAll: '<ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">';
			nextPutAll: '<IsTruncated>' , aBoolean printString , '</IsTruncated>';
			nextPutAll: '<EncodingType>url</EncodingType>'.
		keys do: [ :each |
			out
				nextPutAll: '<Contents><Key>' , each urlEncoded , '</Key>';
				nextPutAll: '<LastModified>2026-12-06T04:29:07Z</LastModified>';
				nextPutAll: '<ETag>"e"</ETag><Size>1</Size>';
				nextPutAll: '<StorageClass>STANDARD</StorageClass></Contents>' ].
		out nextPutAll: '</ListBucketResult>' ])
]

{ #category : #fixtures }
AWSS3RequestTest >> stubWithPages: responses [
	^ AWSHttpClientStub new
		cannedResponses: responses;
		yourself
]

{ #category : #fixtures }
AWSS3RequestTest >> xmlResponse: aString [
	^ ZnResponse ok: (ZnEntity with: aString type: ZnMimeType applicationXml)
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testGetBucketAnswersXmlOfOnePage [
	| stub |
	stub := self listingStub.
	self assert: ((self bucketWithStub: stub) getBucket isKindOf: XMLDocument).
	self assert: stub recordedUrl query isEmptyOrNil
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsAnswersOneS3ObjectPerContentsElement [
	| objects |
	objects := (self bucketWithStub: self listingStub) listObjects.
	self
		assert: (objects collect: [ :each | each key ]) asArray
		equals: #( 'a/sample.txt' 'b.txt' ).
	self assert: (objects allSatisfy: [ :each | each class = S3Object ])
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsDecodesUrlEncodedKey [
	"S3 encodes a space as + under encoding-type=url; floci uses %20."
	| key objects |
	key := 'a b+c' , String cr , 'd'.
	objects := (self bucketWithStub: (self stubWithPages: {
		(self pageWithKeys: { key } truncated: false) })) listObjects.
	self assert: objects first key equals: key.
	self assert: 'a+b%2Bc%0Dd' urlDecoded equals: key
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsKeepsKeysRawWithoutEncodingType [
	"A server that ignores encoding-type=url sends raw keys and no EncodingType."
	| stub |
	stub := AWSHttpClientStub new
		cannedResponse: (self xmlResponse:
			'<ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">'
			, '<IsTruncated>false</IsTruncated>'
			, '<Contents><Key>c++/a%zz</Key><Size>1</Size></Contents>'
			, '</ListBucketResult>');
		yourself.
	self assert: (self bucketWithStub: stub) listObjects first key equals: 'c++/a%zz'
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectPrefixStillAnswersXml [
	"The deprecated singular selector keeps answering one page of XML."
	| stub result |
	stub := self listingStub.
	result := [ (self bucketWithStub: stub) listObjectPrefix: 'a/' ]
		on: Deprecation
		do: [ :warning | warning resume ].
	self assert: (result isKindOf: XMLDocument).
	self assert: (stub recordedUrl query at: 'prefix') equals: 'a/'
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsDoHandsOverEachPageBeforeTheNextRequest [
	| stub seen |
	stub := self stubWithPages: {
		(self pageWithKeys: #( 'a' 'b' ) truncated: true).
		(ZnResponse serverError: 'down') }.
	seen := OrderedCollection new.
	self
		should: [ (self bucketWithStub: stub) listObjectsDo: [ :each | seen add: each key ] ]
		raise: Error.
	self assert: seen asArray equals: #( 'a' 'b' )
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsOfEmptyBucketIsEmpty [
	| stub |
	stub := AWSHttpClientStub new
		cannedResponse: (self xmlResponse: '<?xml version="1.0" encoding="UTF-8"?>'
			, '<ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">'
			, '<Name>my-bucket</Name><IsTruncated>false</IsTruncated></ListBucketResult>');
		yourself.
	self assert: (self bucketWithStub: stub) listObjects isEmpty
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsParsesEntryValues [
	| object |
	object := (self bucketWithStub: self listingStub) listObjects first.
	self assert: object key equals: 'a/sample.txt'.
	self assert: object size equals: 11.
	self
		assert: object lastModified
		equals: (DateAndTime fromString: '2026-12-06T04:29:07Z').
	self assert: object eTag equals: '"5eb63bbbe01eeed093cb22bb8f5acdc3"'.
	self assert: object storageClass equals: 'STANDARD'
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsPrefixFollowsTruncatedListing [
	| stub objects |
	stub := self stubWithPages: {
		(self pageWithKeys: { 'a/1'. 'a/2&' , String cr } truncated: true).
		(self pageWithKeys: #( 'a/4' ) truncated: false) }.
	objects := (self bucketWithStub: stub) listObjectsPrefix: 'a/'.
	self
		assert: (objects collect: [ :each | each key ]) asArray
		equals: { 'a/1'. 'a/2&' , String cr. 'a/4' }.
	self assert: stub recordedUrls size equals: 2.
	self deny: (stub recordedUrls first query includesKey: 'marker').
	self assert: (stub recordedUrl query at: 'prefix') equals: 'a/'.
	self assert: (stub recordedUrl query at: 'marker') equals: 'a/2&' , String cr
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsPrefixSendsPrefixAndEncodingType [
	| stub |
	stub := self listingStub.
	(self bucketWithStub: stub) listObjectsPrefix: 'a/'.
	self assert: (stub recordedUrl query at: 'prefix') equals: 'a/'.
	self assert: (stub recordedUrl query at: 'encoding-type') equals: 'url'
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsSignalsWhenTruncatedListingDoesNotAdvance [
	| page |
	page := [ self pageWithKeys: #( 'a' ) truncated: true ].
	self
		should: [ (self bucketWithStub: (self stubWithPages: { page value. page value }))
			listObjects ]
		raise: AWSException
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testS3ObjectLeavesMissingValuesNil [
	| object |
	object := S3Object fromXmlElement:
		(XMLDOMParser parse: '<Contents><Key>k</Key></Contents>') root.
	self assert: object key equals: 'k'.
	self assert: object size isNil.
	self assert: object lastModified isNil.
	self assert: object eTag isNil.
	self assert: object storageClass isNil
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testS3ObjectWithoutKeyPrints [
	self assert: S3Object new printString equals: 'a S3Object'.
	self
		assert: (S3Object new key: 'b.txt'; yourself) printString
		equals: 'a S3Object(b.txt)'
]

{ #category : #fixtures }
AWSS3RequestTest >> stubAnswering: aZnResponse [
	^ AWSHttpClientStub new
		cannedResponse: aZnResponse;
		yourself
]

{ #category : #'tests-errors' }
AWSS3RequestTest >> testErrorWithHtmlBodySignalsStatusLine [
	"A proxy or load balancer may answer an error with an HTML page."
	| response |
	response := ZnResponse new
		statusLine: (ZnStatusLine code: 502);
		headers: ZnHeaders defaultResponseHeaders;
		entity: (ZnEntity html: '<html><body>Bad Gateway</body></html>');
		yourself.
	self
		should: [ (self bucketWithStub: (self stubAnswering: response)) getObject: 'a' ]
		raise: AWSException
		withExceptionDo: [ :e | self assert: e messageText equals: '502 Bad Gateway' ]
]

{ #category : #'tests-errors' }
AWSS3RequestTest >> testErrorWithoutBodySignalsStatusLine [
	"S3 answers HEAD requests, and some errors, without a body."
	| response |
	response := ZnResponse new
		statusLine: (ZnStatusLine code: 403);
		headers: ZnHeaders defaultResponseHeaders;
		yourself.
	self
		should: [ (self bucketWithStub: (self stubAnswering: response)) getObject: 'a' ]
		raise: AWSException
		withExceptionDo: [ :e | self assert: e messageText equals: '403 Forbidden' ]
]

{ #category : #'tests-errors' }
AWSS3RequestTest >> testErrorWithXmlBodySignalsItsCode [
	| response |
	response := ZnResponse new
		statusLine: (ZnStatusLine code: 404);
		headers: ZnHeaders defaultResponseHeaders;
		entity: (ZnEntity
			with: '<?xml version="1.0" encoding="UTF-8"?><Error><Code>NoSuchKey</Code>'
				, '<Message>The specified key does not exist.</Message></Error>'
			type: ZnMimeType applicationXml);
		yourself.
	self
		should: [ (self bucketWithStub: (self stubAnswering: response)) getObject: 'a' ]
		raise: AWSException
		withExceptionDo: [ :e | self assert: e messageText equals: 'NoSuchKey' ]
]

{ #category : #'tests-tagging' }
AWSS3RequestTest >> testAtKeyPutTagsSendsSignedContentMd5 [
	| stub request body |
	stub := self okStub.
	(self bucketWithStub: stub)
		atKey: 'dir/o.txt'
		putTags: (Dictionary newFrom: { 'env' -> 'prod'. 'a b' -> 'x&y<z' }).
	request := stub recordedRequest.
	body := request entity bytes.
	self assert: request method equals: #PUT.
	self assert: (stub recordedUrl query includesKey: 'tagging').
	self assert: stub recordedUrl path equals: 'dir/o.txt'.
	self
		assert: body utf8Decoded
		equals: '<Tagging xmlns="http://s3.amazonaws.com/doc/2006-03-01/"><TagSet>'
			, '<Tag><Key>a b</Key><Value>x&amp;y&lt;z</Value></Tag>'
			, '<Tag><Key>env</Key><Value>prod</Value></Tag></TagSet></Tagging>'.
	self
		assert: (request headers at: 'Content-MD5')
		equals: (MD5 new hashMessage: body) base64Encoded.
	self assert: ((request headers at: 'Authorization') includesSubstring: 'content-md5')
]

{ #category : #'tests-tagging' }
AWSS3RequestTest >> testTagsAtAnswersTagDictionary [
	| stub tags |
	stub := self stubAnswering: (self xmlResponse:
		'<?xml version="1.0" encoding="UTF-8"?>'
		, '<Tagging xmlns="http://s3.amazonaws.com/doc/2006-03-01/"><TagSet>'
		, '<Tag><Key>env</Key><Value>prod</Value></Tag>'
		, '<Tag><Key>a b</Key><Value>x&amp;y</Value></Tag></TagSet></Tagging>').
	tags := (self bucketWithStub: stub) tagsAt: 'dir/o.txt'.
	self assert: tags equals: (Dictionary newFrom: { 'env' -> 'prod'. 'a b' -> 'x&y' }).
	self assert: stub recordedRequest method equals: #GET.
	self assert: (stub recordedUrl query includesKey: 'tagging').
	self assert: stub recordedUrl path equals: 'dir/o.txt'
]

{ #category : #'tests-errors' }
AWSS3RequestTest >> testErrorWithMalformedXmlBodySignalsStatusLine [
	| response |
	response := ZnResponse new
		statusLine: (ZnStatusLine code: 500);
		headers: ZnHeaders defaultResponseHeaders;
		entity: (ZnEntity with: '<Error><Code>Trunc' type: ZnMimeType applicationXml);
		yourself.
	self
		should: [ (self bucketWithStub: (self stubAnswering: response)) getObject: 'a' ]
		raise: AWSException
		withExceptionDo: [ :e |
			self assert: e messageText equals: '500 Internal Server Error'.
			self assert: e properties equals: '<Error><Code>Trunc' ]
]

{ #category : #'tests-errors' }
AWSS3RequestTest >> testErrorWithNestedCodeSignalsItsCode [
	"SNS and STS put Code under <ErrorResponse><Error>; they share this code."
	| response |
	response := ZnResponse new
		statusLine: (ZnStatusLine code: 403);
		headers: ZnHeaders defaultResponseHeaders;
		entity: (ZnEntity
			with: '<ErrorResponse><Error><Type>Sender</Type>'
				, '<Code>InvalidClientTokenId</Code><Message>bad token</Message>'
				, '</Error><RequestId>r</RequestId></ErrorResponse>'
			type: ZnMimeType applicationXml);
		yourself.
	self
		should: [ (self bucketWithStub: (self stubAnswering: response)) getObject: 'a' ]
		raise: AWSException
		withExceptionDo: [ :e | self assert: e messageText equals: 'InvalidClientTokenId' ]
]

{ #category : #'tests-tagging' }
AWSS3RequestTest >> testAtKeyPutTagsSendsNonStringValuesAsStrings [
	| stub |
	stub := self okStub.
	(self bucketWithStub: stub)
		atKey: 'o'
		putTags: (Dictionary newFrom: { 'version' -> 2. #env -> 'prod' }).
	self assert: (stub recordedRequest entity bytes utf8Decoded includesSubstring:
		'<Tag><Key>env</Key><Value>prod</Value></Tag><Tag><Key>version</Key><Value>2</Value>')
]

{ #category : #'tests-tagging' }
AWSS3RequestTest >> testTagsAtSignalsWhenResponseIsNotXml [
	| stub |
	stub := self stubAnswering: (ZnResponse ok: (ZnEntity text: '<Tagging/>')).
	self
		should: [ (self bucketWithStub: stub) tagsAt: 'o' ]
		raise: AWSException
		withExceptionDo: [ :e |
			self assert: e messageText equals: 'Expected an XML response from S3' ]
]

{ #category : #'tests-listing' }
AWSS3RequestTest >> testListObjectsSignalsWhenResponseIsNotXml [
	| stub |
	stub := self stubAnswering: (ZnResponse ok: (ZnEntity text: 'not xml')).
	self should: [ (self bucketWithStub: stub) listObjects ] raise: AWSException
]

{ #category : #'tests-tagging' }
AWSS3RequestTest >> testTagsAtWithoutTagsIsEmpty [
	| stub |
	stub := self stubAnswering: (self xmlResponse:
		'<Tagging xmlns="http://s3.amazonaws.com/doc/2006-03-01/"><TagSet></TagSet></Tagging>').
	self assert: ((self bucketWithStub: stub) tagsAt: 'o.txt') isEmpty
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
