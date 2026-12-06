"
I am the DynamoDBOperations subclass for the DynamoDB DescribeTable action.
I only answer the operationType; DynamoDBTable>>describeTable creates me and
fills in the TableName.
"
Class {
	#name : #DynamoDBDescribeTable,
	#superclass : #DynamoDBOperations,
	#category : #'AWS-DynamoDB-Operations'
}

{ #category : #constants }
DynamoDBDescribeTable >> operationType [
	^ 'DescribeTable'.
]
