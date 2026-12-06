"
I am the AWSConfig for AWS Lambda. My defaultServiceName is lambda. My
class-side default answers a cached plain instance with no region set; the
class-side initialize clears it.
"
Class {
	#name : #AWSLambdaConfig,
	#superclass : #AWSConfig,
	#classInstVars : [
		'default'
	],
	#category : #'AWS-Lambda-Core'
}

{ #category : #'instance creation' }
AWSLambdaConfig class >> default [
	default ifNil: [ default := self new ].
	^default
]

{ #category : #'class initialization' }
AWSLambdaConfig class >> initialize [
	default := nil.
]

{ #category : #defaults }
AWSLambdaConfig >> defaultServiceName [
	^ 'lambda'
]
