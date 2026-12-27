"
I represent one object entry of an S3 bucket listing: one <Contents> element
of a ListObjects (ListBucketResult) response. S3Bucket>>listObjects and
listObjectsPrefix: answer a collection of me.

I hold only the values that the listing carries: key, size (an Integer),
lastModified (a DateAndTime), eTag (as S3 sends it, with its double quotes)
and storageClass. A value that the element lacks stays nil. I hold no bucket
or service, and I do not fetch the object's body or tags; use
S3Bucket>>getObject: with my key for the body.

Create me from a parsed <Contents> element with fromXmlElement:, or with
fromUrlEncodedXmlElement: when the listing was requested with
encoding-type=url, so that S3 percent-encoded the key.
"
Class {
	#name : #S3Object,
	#superclass : #Object,
	#instVars : [
		'key',
		'size',
		'lastModified',
		'eTag',
		'storageClass'
	],
	#category : #'AWS-S3-Base'
}

{ #category : #'instance creation' }
S3Object class >> fromUrlEncodedXmlElement: anXMLElement [
	| object |
	object := self fromXmlElement: anXMLElement.
	^ object
		key: object key urlDecoded;
		yourself
]

{ #category : #'instance creation' }
S3Object class >> fromXmlElement: anXMLElement [
	| modified |
	modified := anXMLElement contentStringAt: 'LastModified'.
	^ self new
		key: (anXMLElement contentStringAt: 'Key');
		size: (anXMLElement contentStringAt: 'Size') asInteger;
		lastModified: (modified ifNotEmpty: [ DateAndTime fromString: modified ] ifEmpty: [ nil ]);
		eTag: ((anXMLElement contentStringAt: 'ETag') ifEmpty: [ nil ]);
		storageClass: ((anXMLElement contentStringAt: 'StorageClass') ifEmpty: [ nil ]);
		yourself
]

{ #category : #accessing }
S3Object >> eTag [
	^ eTag
]

{ #category : #accessing }
S3Object >> eTag: aString [
	eTag := aString
]

{ #category : #accessing }
S3Object >> key [
	^ key
]

{ #category : #accessing }
S3Object >> key: aString [
	key := aString
]

{ #category : #accessing }
S3Object >> lastModified [
	^ lastModified
]

{ #category : #accessing }
S3Object >> lastModified: aDateAndTime [
	lastModified := aDateAndTime
]

{ #category : #printing }
S3Object >> printOn: aStream [
	super printOn: aStream.
	self key ifNotNil: [ :aKey |
		aStream
			nextPut: $(;
			nextPutAll: aKey;
			nextPut: $) ]
]

{ #category : #accessing }
S3Object >> size [
	^ size
]

{ #category : #accessing }
S3Object >> size: anInteger [
	size := anInteger
]

{ #category : #accessing }
S3Object >> storageClass [
	^ storageClass
]

{ #category : #accessing }
S3Object >> storageClass: aString [
	storageClass := aString
]
