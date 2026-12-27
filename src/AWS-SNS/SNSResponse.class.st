"
I am the AWSResponse for SNS, whose API answers XML. parsedBody parses an XML
body with XMLDOMParser and answers the raw contents for any other body. On an
error status AWSResponse>>value signals an AWSException whose messageText is
the Code element of the error document (errorMessageIn:), or the HTTP status
line when the body is missing, is not XML, or cannot be parsed.
"
Class {
	#name : #SNSResponse,
	#superclass : #AWSResponse,
	#category : #'AWS-SNS'
}

{ #category : #'error handling' }
SNSResponse >> errorMessageIn: errorBody [
	^ self xmlErrorCodeIn: errorBody
]

{ #category : #private }
SNSResponse >> parsedBody [
	^ (self response hasEntity and: [ self response contentType sub = 'xml' ])
		ifTrue: [ XMLDOMParser parse: self response contents readStream ]
		ifFalse: [ self response contents ]
]
