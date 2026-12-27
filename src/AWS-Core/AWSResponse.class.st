"
I wrap a ZnResponse (on:) and turn it into a result with value. On a
success status value answers parsedBody, the body parsed as JSON with
NeoJSONReader. On an error status it signals an AWSException through
signalError:messageText:. Its properties are the parsed error body, or the
raw contents when the body is missing or cannot be parsed (for example an
HTML page from a proxy); its messageText is errorMessageIn: the body (the
message field of a JSON body), or the HTTP status line when there is none.
AWSClient>>readFromResponse: creates me through defaultResponseClass;
S3Response, SNSResponse and STSResponse override parsedBody to parse XML and
errorMessageIn: to answer xmlErrorCodeIn:.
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
	"Answer the parsed body on a success status. Otherwise signal an
	 AWSException; when the error body cannot be parsed (missing, or in another
	 format such as a proxy's HTML page), its raw contents are kept instead."
	| errorBody |
	self response isSuccess
		ifTrue: [ ^ self parsedBody ].
	errorBody := [ self parsedBody ] on: Error do: [ self response contents ].
	^ self signalError: errorBody messageText: (self errorMessageIn: errorBody)
]

{ #category : #'error handling' }
AWSResponse >> errorMessageIn: errorBody [
	"Answer the message field of a JSON error body, or nil. XML subclasses
	 answer the error code instead."
	^ errorBody isDictionary
		ifTrue: [ errorBody at: 'message' ifAbsent: [ nil ] ]
		ifFalse: [ nil ]
]

{ #category : #private }
AWSResponse >> parsedBody [
	"Answer the body parsed as JSON. XML subclasses parse XML instead."
	^ NeoJSONReader fromString: self response contents
]

{ #category : #'error handling' }
AWSResponse >> signalError: errorBody messageText: aStringOrNil [
	"Signal my exception class with errorBody as its properties. Without a
	 message from the body, use the HTTP status line, such as '403 Forbidden'."
	^ self defaultExceptionClass new
		properties: errorBody;
		signal: (aStringOrNil isEmptyOrNil
			ifTrue: [ self statusLineText ]
			ifFalse: [ aStringOrNil ])
]

{ #category : #'error handling' }
AWSResponse >> statusLineText [
	^ self response code printString , ' ' , self response statusLine reason
]

{ #category : #'error handling' }
AWSResponse >> xmlErrorCodeIn: errorBody [
	"Answer the first Code element of an XML error body (an XMLDocument), or nil
	 when the body is missing or is not XML. S3 puts Code directly under <Error>;
	 SNS and STS put it under <ErrorResponse><Error>. AWS-Core does not depend on
	 XMLParser, so I test the body by its protocol instead of its class."
	(errorBody respondsTo: #allElements) ifFalse: [ ^ nil ].
	^ (errorBody allElements detect: [ :each | each name = 'Code' ] ifNone: [ nil ])
		ifNotNil: [ :code | code contentString ]
]
