"
I am the DynamoDBOperations subclass for the DynamoDB GetItem action. key:
and consistentRead: store the Key and ConsistentRead request parameters in my
modifiers. DynamoDBTable>>getItemBy: creates me; DynamoDBTable>>getItem:
sends me.
"
Class {
	#name : #DynamoDBGetItem,
	#superclass : #DynamoDBOperations,
	#category : #'AWS-DynamoDB-Operations'
}

{ #category : #public }
DynamoDBGetItem >> consistentRead: aBoolean [
	self modifiers at:'ConsistentRead' put: aBoolean
]

{ #category : #public }
DynamoDBGetItem >> key: aJsonObject [
	self modifiers at:'Key' put: aJsonObject
]

{ #category : #constants }
DynamoDBGetItem >> operationType [
	^ 'GetItem'.
]
