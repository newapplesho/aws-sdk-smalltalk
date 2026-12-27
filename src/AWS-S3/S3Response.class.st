"
I am the AWSResponse for S3. value parses an XML body with XMLDOMParser and
answers the raw contents for any other body. On an error status I signal an
AWSException whose messageText is the Code element of the error document, or
the HTTP status line when the body is missing or is not XML.
"
Class {
	#name : #S3Response,
	#superclass : #AWSResponse,
	#category : #'AWS-S3-Base'
}

{ #category : #evaluating }
S3Response >> value [
	| result |
	result := (self response hasEntity and: [ self response contentType sub = 'xml' ])
		ifTrue: [ XMLDOMParser parse: self response contents readStream ]
		ifFalse: [ self response contents ].
	self response isSuccess
		ifTrue: [ ^ result ].
	^ self signalError: result messageText: (self xmlErrorCodeIn: result)
]
