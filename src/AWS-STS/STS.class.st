"
I am the AWSService facade for AWS STS. assumeRoleRoleArn:roleSessionName:
and getSessionToken POST a signed Action query and answer the parsed XML
from an STSClient. I do not copy the returned credentials into any
AWSConfig. I use AWSSTSConfig.
"
Class {
	#name : #STS,
	#superclass : #AWSService,
	#category : #'AWS-STS'
}

{ #category : #public }
STS >> assumeRoleRoleArn: aRoleArnString roleSessionName: roleSessionName [
	| url request |
	"Set each value with queryAt:put: so ZnUrl percent-encodes it; a & or =
	 inside an argument cannot add another query parameter."
	url := '/' asZnUrl.
	url
		queryAt: 'Action' put: 'AssumeRole';
		queryAt: 'Version' put: self awsConfig apiVersion;
		queryAt: 'RoleArn' put: aRoleArnString;
		queryAt: 'RoleSessionName' put: roleSessionName.

	request := ZnRequest empty.
	request method: #POST.
	request url: url.
	request entity: (ZnEntity text: '').
	request headers at: 'host' put: self awsConfig endpoint.
	^ self client request: (self signRequest: request) andOption: nil
]

{ #category : #defaults }
STS >> defaultClient [
	^ STSClient awsConfig: self awsConfig
]

{ #category : #defaults }
STS >> defaultConfigClass [
	^ AWSSTSConfig
]

{ #category : #public }
STS >> getSessionToken [
	| request |
	request := ZnRequest empty.
	request method: #POST.
	request url: '/?Action=GetSessionToken&Version=', self awsConfig apiVersion.
	request entity: (ZnEntity text: '').
	request headers at: 'host' put: self awsConfig endpoint.
	^ self client request: (self signRequest: request) andOption: nil
]
