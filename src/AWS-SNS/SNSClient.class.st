"
I am the AWSClient used by AWSSNS. My request:andOption: passes the
ZnResponse through readFromResponse:, so callers get the SNSResponse value:
a parsed XML document or the raw contents, or an AWSException on an error
status.
"
Class {
	#name : #SNSClient,
	#superclass : #AWSClient,
	#category : #'AWS-SNS'
}

{ #category : #defaults }
SNSClient >> defaultResponseClass [
	^ SNSResponse 
]

{ #category : #'low-level-api' }
SNSClient >> request: request andOption: anObject [
	^ self readFromResponse: (super request: request andOption: anObject).
]
