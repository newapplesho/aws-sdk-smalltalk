"
I wrap a ZnResponse (on:) and turn it into a result with value: I parse the
body as JSON with NeoJSONReader, answer it on a success status, and
otherwise signal an AWSException carrying the parsed body and its message
field. AWSClient>>readFromResponse: creates me through defaultResponseClass;
S3Response, SNSResponse and STSResponse override value for XML bodies.
"
Class {
	#name : #AWSResponse,
	#superclass : #Object,
	#instVars : [
		'response'
	],
	#category : #'AWS-Core-Base'
}

{ #category : #'instance creation' }
AWSResponse class >> on: znResponse [

	^ self new response: znResponse; yourself.
]

{ #category : #defaults }
AWSResponse >> defaultExceptionClass [
	^ AWSException 
]

{ #category : #accessing }
AWSResponse >> response [
	^ response
]

{ #category : #accessing }
AWSResponse >> response: anObject [
	response := anObject
]

{ #category : #evaluating }
AWSResponse >> value [
	| responseJson exception |
	responseJson := NeoJSONReader fromString: self response contents.
	self response isSuccess
		ifTrue:[ ^ responseJson ].

	exception := self defaultExceptionClass new.
	exception properties: responseJson.
	exception messageText: (responseJson at: 'message' ifAbsent: [ nil ]).
	exception signal.
]
