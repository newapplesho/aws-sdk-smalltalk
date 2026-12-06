"
I am the DynamoDBOperations subclass for the DynamoDB CreateTable action. I
only answer the operationType; the request parameters are put into my
modifiers dictionary directly.
"
Class {
	#name : #DynamoDBCreateTable,
	#superclass : #DynamoDBOperations,
	#category : #'AWS-DynamoDB-Operations'
}

{ #category : #constants }
DynamoDBCreateTable >> operationType [
	^ 'CreateTable'.
]
