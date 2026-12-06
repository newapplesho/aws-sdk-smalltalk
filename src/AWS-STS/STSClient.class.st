"
I am the AWSClient used by STS. My request:andOption: passes the ZnResponse
through readFromResponse:, so callers get the STSResponse value: a parsed
XML document or the raw contents, or an AWSException on an error status.
"
Class {
	#name : #STSClient,
	#superclass : #AWSClient,
	#category : #'AWS-STS'
}

{ #category : #defaults }
STSClient >> defaultResponseClass [
	^ STSResponse
]

{ #category : #'low-level-api' }
STSClient >> request: request andOption: anObject [
	^ self readFromResponse: (super request: request andOption: anObject)
]
