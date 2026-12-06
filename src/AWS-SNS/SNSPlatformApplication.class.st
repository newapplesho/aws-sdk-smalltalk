"
I hold the ARN of an SNS platform application (arn, arn:). No other class
in this repository refers to me.
"
Class {
	#name : #SNSPlatformApplication,
	#superclass : #Object,
	#instVars : [
		'arn'
	],
	#category : #'AWS-SNS'
}

{ #category : #accessing }
SNSPlatformApplication >> arn [
	^ arn
]

{ #category : #accessing }
SNSPlatformApplication >> arn: anObject [
	arn := anObject
]
