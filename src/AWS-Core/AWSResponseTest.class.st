"
I test how AWSResponse turns an error status into an AWSException: the
message field of a JSON body, and the HTTP status line when the body is
missing or is not JSON. I also test xmlErrorCodeIn:, which the XML response
classes of the other packages use.

Pure offline unit tests: I build ZnResponse objects by hand. No network is
used.
"
Class {
	#name : #AWSResponseTest,
	#superclass : #TestCase,
	#category : #'AWS-Core-Tests'
}

{ #category : #fixtures }
AWSResponseTest >> errorWithCode: anInteger entity: anEntityOrNil [
	| response |
	response := ZnResponse new
		statusLine: (ZnStatusLine code: anInteger);
		headers: ZnHeaders defaultResponseHeaders;
		yourself.
	anEntityOrNil ifNotNil: [ :entity | response entity: entity ].
	^ response
]

{ #category : #fixtures }
AWSResponseTest >> exceptionFrom: aZnResponse [
	^ [ (AWSResponse on: aZnResponse) value. nil ]
		on: AWSException
		do: [ :exception | exception return: exception ]
]

{ #category : #'tests-errors' }
AWSResponseTest >> testErrorWithHtmlBodySignalsStatusLine [
	| exception |
	exception := self exceptionFrom: (self
		errorWithCode: 502
		entity: (ZnEntity html: '<html><body>Bad Gateway</body></html>')).
	self assert: exception messageText equals: '502 Bad Gateway'.
	self assert: (exception properties includesSubstring: 'Bad Gateway')
]

{ #category : #'tests-errors' }
AWSResponseTest >> testErrorWithJsonBodySignalsItsMessage [
	| exception |
	exception := self exceptionFrom: (self
		errorWithCode: 400
		entity: (ZnEntity
			with: '{"__type":"ValidationException","message":"bad input"}'
			type: ZnMimeType applicationJson)).
	self assert: exception messageText equals: 'bad input'.
	self assert: (exception properties at: '__type') equals: 'ValidationException'
]

{ #category : #'tests-errors' }
AWSResponseTest >> testErrorWithoutBodySignalsStatusLine [
	| exception |
	exception := self exceptionFrom: (self errorWithCode: 403 entity: nil).
	self assert: exception messageText equals: '403 Forbidden'.
	self assert: exception properties isNil
]

{ #category : #'tests-errors' }
AWSResponseTest >> testSuccessAnswersParsedJson [
	| response |
	response := ZnResponse ok:
		(ZnEntity with: '{"a":1}' type: ZnMimeType applicationJson).
	self assert: ((AWSResponse on: response) value at: 'a') equals: 1
]

{ #category : #'tests-errors' }
AWSResponseTest >> testXmlErrorCodeInNonXmlBodyIsNil [
	| response |
	response := AWSResponse on: (self errorWithCode: 500 entity: nil).
	self assert: (response xmlErrorCodeIn: nil) isNil.
	self assert: (response xmlErrorCodeIn: '<html/>') isNil
]
