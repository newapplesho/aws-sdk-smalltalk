"
I am the AWSService facade for Amazon S3 at the bucket level: listBuckets,
createBucket:, deleteBucket:, bucketNamed: and getBucket:. My
createRequest:url:method:andBucketName: builds a request whose host is
<bucket>.<endpoint> when a bucket name is given, sets x-amz-content-sha256
and signs it; S3Bucket also uses it. unsignedRequest:url:method:andBucketName:
builds the same request without signing it, for requests that need another
signed header first. I use AWSS3Config and S3Client.
"
Class {
	#name : #AWSS3,
	#superclass : #AWSService,
	#category : #'AWS-S3-Base'
}

{ #category : #public }
AWSS3 >> bucketNamed: bucketNameString [
	^ S3Bucket named: bucketNameString 
]

{ #category : #public }
AWSS3 >> createBucket: bucketNameString [
	| request  requestBody |
	
	requestBody := '<CreateBucketConfiguration xmlns="http://s3.amazonaws.com/doc/2006-03-01/"> 
  <LocationConstraint>', self awsConfig regionName ,'</LocationConstraint> 
</CreateBucketConfiguration >'.

	request := self createRequest: requestBody url: '/' method: #PUT andBucketName: bucketNameString.
	^ self client request: request andOption: nil.
]

{ #category : #private }
AWSS3 >> createRequest: aRequestBody url: url method: method [

	^ self createRequest: aRequestBody url: url method: method andBucketName: nil
]

{ #category : #private }
AWSS3 >> createRequest: aRequestBody url: url method: method andBucketName: bucketNameString [
	^ self signRequest: (self
		unsignedRequest: aRequestBody
		url: url
		method: method
		andBucketName: bucketNameString)
]

{ #category : #private }
AWSS3 >> unsignedRequest: aRequestBody url: url method: method andBucketName: bucketNameString [
	"Build the request without signing it, so that a caller can add a header that
	 must be signed (such as Content-MD5) before sending it to signRequest:.
	 aRequestBody is a String or a ByteArray."
	| hostUrl request |
	hostUrl := bucketNameString
		ifNil: [ self awsConfig endpoint ]
		ifNotNil: [ bucketNameString, '.', self awsConfig endpoint ].

	request := ZnRequest empty.
	request method: method.
	request url: url.
	request entity: (ZnEntity
		readBinaryFrom: aRequestBody asByteArray readStream
		usingType: ZnMimeType textPlain
		andLength: aRequestBody byteSize).
	request headers at: 'host' put: hostUrl.
	request headers at: 'x-amz-content-sha256' put: (SHA256 new hashMessage: aRequestBody) hex.
	^ request
]

{ #category : #defaults }
AWSS3 >> defaultClientClass [
	^ S3Client 
]

{ #category : #defaults }
AWSS3 >> defaultConfigClass [
	^ AWSS3Config
]

{ #category : #public }
AWSS3 >> deleteBucket: bucketNameString [
	| request|
	request := self createRequest: '' url: '/' method: #DELETE  andBucketName: bucketNameString.
	^ self client request: request andOption: nil.
	
]

{ #category : #public }
AWSS3 >> getBucket: bucketNameString [
	^ S3Bucket new bucketName: bucketNameString 
]

{ #category : #public }
AWSS3 >> listBuckets [
	| request xml |
	request := self createRequest: '' url: '/' method: #GET.
	xml := self client request: request andOption: nil.
	^ (xml allElements select: [ :each | each name = 'Bucket' ])
		collect: [ :each | S3Bucket named: (each contentStringAt: 'Name') ]
]
