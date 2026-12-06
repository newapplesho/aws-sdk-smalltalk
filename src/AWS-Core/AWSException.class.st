"
I am the single error class signalled by this SDK. A response class
(AWSResponse and its XML subclasses) sets my properties to the parsed error
body, either a JSON object or an XML document, and my messageText to the
error message or code before signalling me. There are no per-service
subclasses of me.
"
Class {
	#name : #AWSException,
	#superclass : #Error,
	#instVars : [
		'properties'
	],
	#category : #'AWS-Core-Core'
}

{ #category : #accessing }
AWSException >> message [
	^ self properties message
]

{ #category : #accessing }
AWSException >> properties [
	^ properties
]

{ #category : #accessing }
AWSException >> properties: anObject [
	properties := anObject
]
