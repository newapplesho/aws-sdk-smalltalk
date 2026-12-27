"
I wrap a ZnResponse (on:) and turn it into a result with value: I parse the
body as JSON with NeoJSONReader and answer it on a success status.
On an error status I signal an AWSException through
signalError:messageText:. Its properties are the parsed error body, or the
raw contents when the body is missing or is not JSON (for example an HTML
page from a proxy); its messageText is the body's message field, or the HTTP
status line when there is none. AWSClient>>readFromResponse: creates me
through defaultResponseClass; S3Response, SNSResponse and STSResponse
override value for XML bodies and use xmlErrorCodeIn:.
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
	| errorBody |
	self response isSuccess
		ifTrue: [ ^ NeoJSONReader fromString: self response contents ].
	errorBody := self jsonErrorBody.
	^ self
		signalError: errorBody
		messageText: (errorBody isDictionary
			ifTrue: [ errorBody at: 'message' ifAbsent: [ nil ] ]
			ifFalse: [ nil ])
]

{ #category : #'error handling' }
AWSResponse >> jsonErrorBody [
	"Answer the error body parsed as JSON, or the raw contents when the body is
	 missing or is not JSON."
	^ [ NeoJSONReader fromString: self response contents ]
		on: Error
		do: [ self response contents ]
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
	"Answer the Code element of an XML error body (an XMLDocument), or nil when
	 the body is missing or is not XML. AWS-Core does not depend on XMLParser,
	 so I test the body by its protocol instead of its class."
	(errorBody respondsTo: #root) ifFalse: [ ^ nil ].
	^ errorBody root ifNotNil: [ :root | root contentStringAt: 'Code' ]
]
