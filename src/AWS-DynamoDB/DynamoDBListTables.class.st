"
I am the DynamoDBOperations subclass for the DynamoDB ListTables action.
exclusiveStartTableName: stores ExclusiveStartTableName in my modifiers.
limit: stores its argument as a string under the lowercase key limit, not
under Limit. DynamoDBTable>>listTables creates me.
"
Class {
	#name : #DynamoDBListTables,
	#superclass : #DynamoDBOperations,
	#category : #'AWS-DynamoDB-Operations'
}

{ #category : #public }
DynamoDBListTables >> exclusiveStartTableName: aString [
	self modifiers at: 'ExclusiveStartTableName' put: aString.
]

{ #category : #public }
DynamoDBListTables >> limit [
	^ self modifiers at: 'limit' ifAbsent: [].
]

{ #category : #public }
DynamoDBListTables >> limit: aNumberOrNumberString [
	| limitNumber |	
	limitNumber := aNumberOrNumberString isNumber 
		ifTrue:[ aNumberOrNumberString asString ]
		ifFalse:[ aNumberOrNumberString ].

	self modifiers at: 'limit' put: limitNumber.
]

{ #category : #constants }
DynamoDBListTables >> operationType [
	^ 'ListTables'.
]
