"
I am the AWSConfig for AWS IAM. My defaultServiceName is iam and my hostUrl
defaults to iam.amazonaws.com, with no region in the host name. Unlike the
other config classes I keep no class-side default instance.
"
Class {
	#name : #AWSIAMConfig,
	#superclass : #AWSConfig,
	#category : #'AWS-Core-Base'
}

{ #category : #defaults }
AWSIAMConfig >> defaultServiceName [
	^ 'iam'
]

{ #category : #accessing }
AWSIAMConfig >> hostUrl [
	^ self
		at: #hostUrl
		ifAbsent: [self hostUrl: self serviceName asLowercase , '.amazonaws.com' ]
]
