"
I represent one S3 bucket (named:) and offer the object-level messages
atKey:putObject:, getObject:, deleteObject:, getBucket/listObjects and
getBucketPrefix:/listObjectsPrefix:. I build requests with my service, an
AWSS3 created on demand unless set with service:, and turn each object key
into URL path segments in urlForKey:.
"
Class {
	#name : #S3Bucket,
	#superclass : #Object,
	#instVars : [
		'bucketName',
		'service'
	],
	#category : #'AWS-S3-Core'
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
	^ self getBucketPrefix: aString
	
]

{ #category : #'public-listing' }
S3Bucket >> listObjects [
	^ self getBucket
	
]

{ #category : #'public-listing' }
S3Bucket >> listObjectsPrefix: aString [
	^ self getBucketPrefix: aString
	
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
