"
I am the AWSClient used by AWSS3. My request:andOption: passes the
ZnResponse through readFromResponse:, so callers get the S3Response value:
a parsed XML document or the raw contents, or an AWSException on an error
status.
"
Class {
	#name : #S3Client,
	#superclass : #AWSClient,
	#category : #'AWS-S3-Core'
}

{ #category : #defaults }
S3Client >> defaultResponseClass [
	^ S3Response 
]

{ #category : #'low-level-api' }
S3Client >> request: request andOption: anObject [
	^ self readFromResponse: (super request: request andOption: anObject).
]
