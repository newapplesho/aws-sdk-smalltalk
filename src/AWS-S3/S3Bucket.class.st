"
I represent one S3 bucket (named:) and offer the object-level messages
atKey:putObject:, getObject: and deleteObject:.

listObjects and listObjectsPrefix: answer the bucket's objects as S3Object
instances; they follow a truncated listing to its last page.
listObjectsDo: and listObjectsPrefix:do: hand each object to a block page by
page instead. getBucket and getBucketPrefix: answer the parsed XML of one
ListObjects page as S3 sends it.

tagsAt: answers an object's tags as a Dictionary and atKey:putTags: replaces
them (GetObjectTagging and PutObjectTagging).

I build requests with my service, an AWSS3 created on demand unless set with
service:, and turn each object key into URL path segments in urlForKey:.
"
Class {
	#name : #S3Bucket,
	#superclass : #Object,
	#instVars : [
		'bucketName',
		'service'
	],
	#category : #'AWS-S3-Base'
}

{ #category : #'instance creation' }
S3Bucket class >> named: bucketName [
	^ self new
		bucketName: bucketName;
		yourself
]

{ #category : #public }
S3Bucket >> atKey: key putObject: anObject [
	| requestBody request |
	requestBody := anObject.
	request := self service createRequest: requestBody url: (self urlForKey: key) method: #PUT andBucketName: self bucketName.
	^ self client request: request andOption: nil.

]

{ #category : #accessing }
S3Bucket >> bucketName [
	
	^ bucketName
]

{ #category : #accessing }
S3Bucket >> bucketName: anObject [
	
	bucketName := anObject
]

{ #category : #accessing }
S3Bucket >> client [
	^ self service client
]

{ #category : #public }
S3Bucket >> deleteObject: key [
	| request requestBody |
	requestBody := ''.
	request := self service createRequest: requestBody url: (self urlForKey: key) method: #DELETE andBucketName: self bucketName.
	^ self client request: request  andOption: nil.
	
]

{ #category : #public }
S3Bucket >> getBucket [
	| request requestBody |
	requestBody := ''.
	request := self service createRequest: requestBody url: '/' method: #GET andBucketName: self bucketName.
	^ self client request: request andOption: nil.
	
	
]

{ #category : #public }
S3Bucket >> getBucketPrefix: aString [
	| request requestBody |
	requestBody := ''.
	request := self service
		createRequest: requestBody
		url: ('/' asZnUrl queryAt: 'prefix' put: aString; yourself)
		method: #GET
		andBucketName: self bucketName.
	^ self client request: request andOption: nil.
	
	
]

{ #category : #public }
S3Bucket >> getObject: aString [
	| request requestBody |
	requestBody := ''.
	request := self service createRequest: requestBody url: (self urlForKey: aString) method: #GET andBucketName: self bucketName.
	^ self client request: request andOption: nil.
	
]

{ #category : #'public-listing' }
S3Bucket >> listObjectPrefix: aString [
	"This selector has a typo (singular 'Object'). It keeps its old behaviour,
	 answering the XML of one page like getBucketPrefix:, so that callers can
	 move off it. Use listObjectsPrefix: for S3Object instances."
	self deprecated: 'Use #listObjectsPrefix: (S3Object instances) or #getBucketPrefix: (XML)'.
	^ self getBucketPrefix: aString
]

{ #category : #'public-listing' }
S3Bucket >> listObjects [
	"Answer all objects of this bucket as S3Object instances.
	 I send one ListObjects request per page (S3 lists at most 1000 objects
	 per page). For the raw XML of one page, use getBucket."
	^ self listObjectsWithPrefix: nil
]

{ #category : #'public-listing' }
S3Bucket >> listObjectsDo: aBlock [
	"Evaluate aBlock with each object of this bucket, an S3Object, page by page,
	 without keeping the whole listing in memory."
	self objectsWithPrefix: nil do: aBlock
]

{ #category : #'public-listing' }
S3Bucket >> listObjectsPrefix: aString [
	"Answer all objects whose key begins with aString as S3Object instances.
	 For the raw XML of one page, use getBucketPrefix:."
	^ self listObjectsWithPrefix: aString
]

{ #category : #'public-listing' }
S3Bucket >> listObjectsPrefix: aString do: aBlock [
	"Evaluate aBlock with each object whose key begins with aString, page by page."
	self objectsWithPrefix: aString do: aBlock
]

{ #category : #private }
S3Bucket >> listObjectsWithPrefix: aStringOrNil [
	| objects |
	objects := OrderedCollection new.
	self objectsWithPrefix: aStringOrNil do: [ :each | objects add: each ].
	^ objects
]

{ #category : #private }
S3Bucket >> objectsWithPrefix: aStringOrNil do: aBlock [
	| marker listing page |
	marker := nil.
	[ listing := self listingWithPrefix: aStringOrNil marker: marker.
	page := self objectsFromListing: listing.
	page do: aBlock.
	self isTruncatedListing: listing ] whileTrue: [
		marker := self markerAfter: marker in: page ]
]

{ #category : #private }
S3Bucket >> isTruncatedListing: anXMLDocument [
	^ (anXMLDocument root contentStringAt: 'IsTruncated') = 'true'
]

{ #category : #private }
S3Bucket >> listingWithPrefix: aPrefixOrNil marker: aMarkerOrNil [
	"encoding-type=url makes S3 percent-encode each Key, so that characters
	 which XML cannot carry unchanged (such as CR) survive the response."
	| url request |
	url := '/' asZnUrl.
	url queryAt: 'encoding-type' put: 'url'.
	aPrefixOrNil ifNotNil: [ :prefix | url queryAt: 'prefix' put: prefix ].
	aMarkerOrNil ifNotNil: [ :marker | url queryAt: 'marker' put: marker ].
	request := self service
		createRequest: ''
		url: url
		method: #GET
		andBucketName: self bucketName.
	^ self xmlFrom: (self client request: request andOption: nil)
]

{ #category : #private }
S3Bucket >> markerAfter: aMarkerOrNil in: aPage [
	"Answer the last key of aPage. S3 sends NextMarker only for requests with a
	 delimiter, so the last key is the marker of the next page. Signal an error when
	 the page brought no new key, because the same request would then repeat forever."
	| next |
	next := aPage ifEmpty: [ aMarkerOrNil ] ifNotEmpty: [ aPage last key ].
	next = aMarkerOrNil ifTrue: [
		AWSException signal: 'Truncated S3 listing did not advance' ].
	^ next
]

{ #category : #private }
S3Bucket >> objectsFromListing: anXMLDocument [
	"S3 sends <EncodingType>url</EncodingType> only when it percent-encoded the
	 keys. A server that ignores encoding-type=url sends them raw; decoding
	 those would turn + into a space."
	| encoded |
	encoded := (anXMLDocument root contentStringAt: 'EncodingType') = 'url'.
	^ (anXMLDocument allElements select: [ :each | each name = 'Contents' ])
		collect: [ :each |
			encoded
				ifTrue: [ S3Object fromUrlEncodedXmlElement: each ]
				ifFalse: [ S3Object fromXmlElement: each ] ]
]

{ #category : #'public-tagging' }
S3Bucket >> atKey: aKey putTags: aDictionary [
	"Replace the tags of the object aKey with aDictionary (tag key -> value).
	 Keys and values are sent as their asString. S3 requires a Content-MD5
	 header on this request (PutObjectTagging)."
	| body request |
	body := (self taggingXml: aDictionary) utf8Encoded.
	request := self service
		unsignedRequest: body
		url: (self taggingUrlForKey: aKey)
		method: #PUT
		andBucketName: self bucketName.
	request headers at: 'Content-MD5' put: (MD5 new hashMessage: body) base64Encoded.
	^ self client request: (self service signRequest: request) andOption: nil
]

{ #category : #'public-tagging' }
S3Bucket >> tagsAt: aKey [
	"Answer the tags of the object aKey (GetObjectTagging) as a Dictionary of
	 tag key -> value. An object without tags answers an empty Dictionary."
	| request xml |
	request := self service
		createRequest: ''
		url: (self taggingUrlForKey: aKey)
		method: #GET
		andBucketName: self bucketName.
	xml := self xmlFrom: (self client request: request andOption: nil).
	^ Dictionary newFrom: ((xml allElements select: [ :each | each name = 'Tag' ])
		collect: [ :each | (each contentStringAt: 'Key') -> (each contentStringAt: 'Value') ])
]

{ #category : #private }
S3Bucket >> taggingUrlForKey: aKey [
	^ (self urlForKey: aKey)
		queryAt: 'tagging' put: '';
		yourself
]

{ #category : #private }
S3Bucket >> taggingXml: aDictionary [
	^ String streamContents: [ :out |
		out nextPutAll: '<Tagging xmlns="http://s3.amazonaws.com/doc/2006-03-01/"><TagSet>'.
		(aDictionary keys asSortedCollection: [ :a :b | a asString <= b asString ]) do: [ :key |
			out
				nextPutAll: '<Tag><Key>' , (self xmlEscaped: key asString) , '</Key><Value>';
				nextPutAll: (self xmlEscaped: (aDictionary at: key) asString) , '</Value></Tag>' ].
		out nextPutAll: '</TagSet></Tagging>' ]
]

{ #category : #private }
S3Bucket >> xmlFrom: aResult [
	"Answer aResult, the value of a successful response, when it is parsed XML.
	 S3Response answers the raw contents when the response is not labelled as
	 XML, as an S3-compatible server or a proxy may do."
	(aResult respondsTo: #allElements) ifFalse: [
		AWSException new
			properties: aResult;
			signal: 'Expected an XML response from S3' ].
	^ aResult
]

{ #category : #private }
S3Bucket >> xmlEscaped: aString [
	^ ((aString copyReplaceAll: '&' with: '&amp;')
		copyReplaceAll: '<' with: '&lt;')
		copyReplaceAll: '>' with: '&gt;'
]

{ #category : #printing }
S3Bucket >> printOn: aStream [
	super printOn: aStream.
	aStream nextPut: $(; nextPutAll: self bucketName; nextPut: $)
]

{ #category : #accessing }
S3Bucket >> service [
	^ service ifNil:[ service := AWSS3 new].
]

{ #category : #accessing }
S3Bucket >> service: anObject [
	^ service := anObject
]

{ #category : #private }
S3Bucket >> urlForKey: aKeyString [
	"Answer the request URL for the object key aKeyString. Each $/-separated
	 part is added as a path segment, so ZnUrl percent-encodes characters such
	 as ? and # instead of parsing them as a query or fragment. A key is taken
	 literally: it must not be percent-encoded by the caller."
	^ '/' asZnUrl
		addPathSegments: (aKeyString splitOn: $/);
		yourself
]
