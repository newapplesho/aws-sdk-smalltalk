"
I am the abstract superclass of the DynamoDB request objects. I keep the
request parameters in a modifiers Dictionary, which DynamoDBTable>>action:
writes as the JSON body, and subclasses answer the action name through
operationType. tableName: stores the TableName parameter.
"
Class {
	#name : #DynamoDBOperations,
	#superclass : #Object,
	#instVars : [
		'modifiers'
	],
	#category : #'AWS-DynamoDB-Operations'
}

{ #category : #accessing }
DynamoDBOperations >> modifiers [
	^ modifiers ifNil: [modifiers := Dictionary new ]
]

{ #category : #accessing }
DynamoDBOperations >> modifiers: anObject [
	modifiers := anObject
]

{ #category : #constants }
DynamoDBOperations >> operationName [
	^ self operationType
]

{ #category : #constants }
DynamoDBOperations >> operationType [
	self subclassResponsibility 
]

{ #category : #accessing }
DynamoDBOperations >> tableName: tableNamStringOrSymbol [
	self modifiers at:'TableName' put: tableNamStringOrSymbol
]
