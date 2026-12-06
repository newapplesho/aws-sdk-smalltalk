"
I am the DynamoDBOperations subclass for the DynamoDB PutItem action. item:,
conditionExpression: and expressionAttributeValues: store the Item,
ConditionExpression and ExpressionAttributeValues request parameters in my
modifiers. The putItem: methods of DynamoDBTable create me.
"
Class {
	#name : #DynamoDBPutItem,
	#superclass : #DynamoDBOperations,
	#category : #'AWS-DynamoDB-Operations'
}

{ #category : #public }
DynamoDBPutItem >> conditionExpression: asString [
	self modifiers at:'ConditionExpression' put: asString.
]

{ #category : #public }
DynamoDBPutItem >> expressionAttributeValues: aJsonObject [
	self modifiers at:'ExpressionAttributeValues' put: aJsonObject.
]

{ #category : #public }
DynamoDBPutItem >> item: anJsonObject [
	self modifiers at:'Item' put: anJsonObject.
]

{ #category : #constants }
DynamoDBPutItem >> operationType [
	^ 'PutItem'.
]
