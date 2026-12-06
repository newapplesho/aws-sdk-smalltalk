"
I am the AWSClient used by the CloudFront service. I add no methods, so
request:andOption: answers the ZnResponse as received, without parsing it
and without signalling AWSException on an error status.
"
Class {
	#name : #CloudFrontClient,
	#superclass : #AWSClient,
	#category : #'AWS-CloudFront'
}
