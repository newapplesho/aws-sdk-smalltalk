"
I am a stub standing in for a ZnClient, used to test AWSClient>>request:andOption:
without a network. I implement the small slice of the ZnClient protocol that
method uses (https, request:, url:, execute, response): I record the request and
url handed to me and return a canned response object. With cannedResponses: each
execute moves on to the next response; recordedUrls holds every url in order.
"
Class {
	#name : #AWSHttpClientStub,
	#superclass : #Object,
	#instVars : [
		'recordedRequest',
		'recordedUrls',
		'cannedResponse',
		'pendingResponses',
		'executed'
	],
	#category : #'AWS-Core-Tests'
}

{ #category : #accessing }
AWSHttpClientStub >> cannedResponse: anObject [
	cannedResponse := anObject
]

{ #category : #accessing }
AWSHttpClientStub >> cannedResponses: aCollection [
	pendingResponses := aCollection asOrderedCollection
]

{ #category : #'zn-client-api' }
AWSHttpClientStub >> execute [
	executed := true.
	pendingResponses ifNotNil: [ :pending | cannedResponse := pending removeFirst ]
]

{ #category : #'zn-client-api' }
AWSHttpClientStub >> https [
	^ self
]

{ #category : #testing }
AWSHttpClientStub >> isExecuted [
	^ executed == true
]

{ #category : #accessing }
AWSHttpClientStub >> recordedRequest [
	^ recordedRequest
]

{ #category : #accessing }
AWSHttpClientStub >> recordedUrl [
	^ self recordedUrls ifEmpty: [ nil ] ifNotEmpty: [ :urls | urls last ]
]

{ #category : #accessing }
AWSHttpClientStub >> recordedUrls [
	^ recordedUrls ifNil: [ recordedUrls := OrderedCollection new ]
]

{ #category : #'zn-client-api' }
AWSHttpClientStub >> request: aRequest [
	recordedRequest := aRequest
]

{ #category : #'zn-client-api' }
AWSHttpClientStub >> response [
	^ cannedResponse
]

{ #category : #'zn-client-api' }
AWSHttpClientStub >> url: aUrl [
	self recordedUrls add: aUrl
]
